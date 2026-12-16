"use client";

import { useCallback, useEffect, useRef, useState } from "react";
import type { RealtimePostgresChangesPayload } from "@supabase/supabase-js";
import { browserSupabase } from "@/lib/browser";
import {
  ITEM_COLUMNS,
  MAX_ITEM_LENGTH,
  MAX_NAME_LENGTH,
  initial,
  participants,
  participantsText,
  relativeTime,
  sortItems,
  type ListItem,
} from "@/lib/list";
import { AddIcon, CheckIcon, ErrorIcon, ListIcon, LockIcon, PersonIcon } from "./icons";

type Props = {
  pageId: string;
  title: string;
  canEdit: boolean; // allow_guest_edit
  initialItems: ListItem[];
};

type Live = "connecting" | "live" | "offline";
type Snack = { key: number; text: string; action?: { label: string; run: () => void } } | null;

const NAME_KEY = "spotnote:name";
const FRESH_MS = 4000; // подсветка нового пункта
const TMP = "tmp-";

/** Вставить/обновить пункт по id (Realtime, ответ на insert) без дублей. */
function upsert(list: ListItem[], item: ListItem): ListItem[] {
  const i = list.findIndex((x) => x.id === item.id);
  if (i === -1) return sortItems([item, ...list]);
  const next = [...list];
  next[i] = { ...next[i], ...item };
  return next;
}

/**
 * D3 — онлайн-список: шапка с бейджем «Живой список» и авторами, поле «Добавьте свой пункт…»,
 * пункты (новые сверху) с галочками, Realtime для list_items.
 */
export function LiveList({ pageId, title, canEdit, initialItems }: Props) {
  const [items, setItems] = useState<ListItem[]>(() => sortItems(initialItems));
  const [live, setLive] = useState<Live>("connecting");
  const [fresh, setFresh] = useState<Set<string>>(() => new Set());
  const [entered, setEntered] = useState<Set<string>>(() => new Set());
  const [draft, setDraft] = useState("");
  const [name, setName] = useState("");
  const [adding, setAdding] = useState(false);
  const [snack, setSnack] = useState<Snack>(null);
  const [now, setNow] = useState(() => Date.now());
  const inputRef = useRef<HTMLInputElement>(null);
  const itemsRef = useRef(items);
  useEffect(() => {
    itemsRef.current = items;
  }, [items]);
  const timers = useRef<number[]>([]);

  const later = useCallback((fn: () => void, ms: number) => {
    timers.current.push(window.setTimeout(fn, ms));
  }, []);

  const markFresh = useCallback(
    (id: string) => {
      setFresh((s) => new Set(s).add(id));
      later(() => setFresh((s) => {
        const n = new Set(s);
        n.delete(id);
        return n;
      }), FRESH_MS);
    },
    [later],
  );

  const showSnack = useCallback(
    (text: string, action?: { label: string; run: () => void }) => {
      const key = Date.now();
      setSnack({ key, text, action });
      later(() => setSnack((s) => (s?.key === key ? null : s)), action ? 7000 : 3000);
    },
    [later],
  );

  // Имя гостя запоминаем между визитами.
  useEffect(() => {
    try {
      setName(localStorage.getItem(NAME_KEY) ?? "");
    } catch {
      /* приватный режим */
    }
  }, []);

  // «3 мин» и т.п. обновляются сами.
  useEffect(() => {
    const t = window.setInterval(() => setNow(Date.now()), 30_000);
    const list = timers.current;
    return () => {
      clearInterval(t);
      list.forEach(clearTimeout);
    };
  }, []);

  // Realtime + свежие данные (HTML мог прийти из кеша до минуты назад).
  useEffect(() => {
    const sb = browserSupabase();
    let cancelled = false;
    let reconnect = false;

    const refetch = async () => {
      const { data, error } = await sb
        .from("list_items")
        .select(ITEM_COLUMNS)
        .eq("page_id", pageId)
        .order("created_at", { ascending: false })
        .limit(500);
      if (cancelled || error || !data) return;
      setItems((prev) => sortItems([...data, ...prev.filter((i) => i.id.startsWith(TMP))]));
    };

    const onChange = (p: RealtimePostgresChangesPayload<ListItem>) => {
      const row = p.new as ListItem;
      if (!row?.id) return;
      // Свой пункт уже в списке (ответ на insert) — не дублируем и не подсвечиваем повторно.
      if (p.eventType === "INSERT" && !itemsRef.current.some((i) => i.id === row.id)) {
        markFresh(row.id);
        setEntered((s) => new Set(s).add(row.id));
      }
      setItems((prev) => upsert(prev, row));
    };

    const filter = `page_id=eq.${pageId}`;
    const channel = sb
      .channel(`list:${pageId}`)
      .on("postgres_changes", { event: "INSERT", schema: "public", table: "list_items", filter }, onChange)
      .on("postgres_changes", { event: "UPDATE", schema: "public", table: "list_items", filter }, onChange)
      .subscribe((status) => {
        if (cancelled) return;
        if (status === "SUBSCRIBED") {
          setLive("live");
          if (reconnect) void refetch();
        } else if (status === "CHANNEL_ERROR" || status === "TIMED_OUT" || status === "CLOSED") {
          setLive("offline");
          reconnect = true;
        }
      });

    void refetch();
    return () => {
      cancelled = true;
      void sb.removeChannel(channel);
    };
  }, [pageId, markFresh]);

  async function add(text: string, author: string | null) {
    const tmp: ListItem = {
      id: `${TMP}${Date.now()}`,
      page_id: pageId,
      text,
      done: false,
      author_name: author,
      created_at: new Date().toISOString(),
    };
    setItems((p) => sortItems([tmp, ...p]));
    setAdding(true);
    const { data, error } = await browserSupabase()
      .from("list_items")
      .insert({ page_id: pageId, text, author_name: author })
      .select(ITEM_COLUMNS)
      .single();
    setAdding(false);
    if (error || !data) {
      setItems((p) => p.filter((i) => i.id !== tmp.id));
      setDraft((d) => d || text);
      showSnack("Не удалось добавить", {
        label: "Повторить",
        run: () => {
          setDraft((d) => (d.trim() === text ? "" : d));
          void add(text, author);
        },
      });
      return;
    }
    setItems((p) => upsert(p.filter((i) => i.id !== tmp.id), data as ListItem));
    markFresh((data as ListItem).id);
  }

  function submit(e: React.FormEvent) {
    e.preventDefault();
    const text = draft.trim();
    if (!text || text.length > MAX_ITEM_LENGTH || adding) return;
    const author = name.trim().slice(0, MAX_NAME_LENGTH) || null;
    try {
      localStorage.setItem(NAME_KEY, name.trim());
    } catch {
      /* приватный режим */
    }
    setDraft("");
    inputRef.current?.focus();
    void add(text, author);
  }

  async function toggle(item: ListItem) {
    if (!canEdit || item.id.startsWith(TMP)) return;
    const next = !item.done;
    setItems((p) => p.map((i) => (i.id === item.id ? { ...i, done: next } : i)));
    const { data, error } = await browserSupabase()
      .from("list_items")
      .update({ done: next })
      .eq("id", item.id)
      .select("id");
    if (error || !data?.length) {
      setItems((p) => p.map((i) => (i.id === item.id ? { ...i, done: !next } : i)));
      showSnack("Не удалось отметить");
    }
  }

  const names = participants(items);
  const total = items.length;
  const done = items.filter((i) => i.done).length;
  const allDone = total > 0 && done === total;
  const tooLong = draft.trim().length > MAX_ITEM_LENGTH;
  const canAdd = draft.trim().length > 0 && !tooLong && !adding;

  return (
    <>
      <header className="list-header">
        <div className="list-header__top">
          <p className="label">Список</p>
          {live === "live" && (
            <span className="live-badge">
              <span className="live-badge__dot" />
              Живой список
            </span>
          )}
          {live === "offline" && <span className="live-badge live-badge--off">Не в сети</span>}
        </div>
        <h1 className="title list-header__title">{title}</h1>
        {names.length > 0 && (
          <div className="participants">
            <span className="avatars" aria-hidden="true">
              {names.slice(0, 3).map((n) => (
                <span className="avatar" key={n}>
                  {initial(n)}
                </span>
              ))}
            </span>
            <span>{participantsText(names)}</span>
          </div>
        )}
      </header>

      {canEdit ? (
        <form className="card composer" onSubmit={submit}>
          <label className="field">
            <AddIcon size={22} />
            <input
              ref={inputRef}
              className="field__input field__input--big"
              value={draft}
              onChange={(e) => setDraft(e.target.value)}
              placeholder="Добавьте свой пункт…"
              aria-label="Новый пункт"
              enterKeyHint="send"
              autoComplete="off"
            />
          </label>
          {tooLong && <p className="field-error">Слишком длинно — до {MAX_ITEM_LENGTH} символов</p>}
          <div className="composer__row">
            <label className="field field--pill">
              <PersonIcon size={18} />
              <input
                className="field__input"
                value={name}
                onChange={(e) => setName(e.target.value)}
                placeholder="Ваше имя"
                aria-label="Ваше имя (по желанию)"
                maxLength={MAX_NAME_LENGTH}
                autoComplete="nickname"
                enterKeyHint="send"
              />
            </label>
            <button className="btn btn--primary btn--48" type="submit" disabled={!canAdd}>
              {adding ? "Добавляю…" : "Добавить"}
            </button>
          </div>
        </form>
      ) : (
        <p className="readonly-note">
          <LockIcon size={18} />
          Список ведёт автор — можно только смотреть
        </p>
      )}

      {total === 0 ? (
        <section className="card empty">
          <div className="icon-circle icon-circle--neutral empty__icon">
            <ListIcon size={32} />
          </div>
          <p className="empty__title">Пока пусто</p>
          <p className="empty__text">
            {canEdit
              ? "Добавьте первый пункт — его увидят все, у кого есть ссылка"
              : "Автор ещё не добавил пункты"}
          </p>
        </section>
      ) : (
        <section className={allDone ? "card items items--all-done" : "card items"}>
          <div className="progress">
            <div className="progress__head">
              <span className="progress__count">
                {allDone && <CheckIcon size={16} />}
                Готово {done} из {total}
              </span>
              <span className="progress__hint">новые сверху</span>
            </div>
            <div className="progress__bar">
              <div className="progress__fill" style={{ width: `${(done / total) * 100}%` }} />
            </div>
          </div>
          <ul className="item-list">
            {items.map((item) => {
              const when = relativeTime(item.created_at, now);
              const cls = [
                "item",
                item.done && "item--done",
                fresh.has(item.id) && "item--new",
                entered.has(item.id) && "item--enter",
                item.id.startsWith(TMP) && "item--pending",
                canEdit && "item--tappable",
              ]
                .filter(Boolean)
                .join(" ");
              const content = (
                <>
                  <span className="check" aria-hidden="true">
                    {item.done && <CheckIcon size={17} />}
                  </span>
                  <span className="item__body">
                    <span className="item__text">{item.text}</span>
                    <span className="item__meta">
                      {item.author_name?.trim() || "Гость"} ·{" "}
                      <span
                        className={when === "только что" ? "item__when--fresh" : undefined}
                        suppressHydrationWarning
                      >
                        {when}
                      </span>
                    </span>
                  </span>
                </>
              );
              return (
                <li key={item.id}>
                  {canEdit ? (
                    <button
                      type="button"
                      className={cls}
                      role="checkbox"
                      aria-checked={item.done}
                      onClick={() => void toggle(item)}
                    >
                      {content}
                    </button>
                  ) : (
                    <div className={cls}>{content}</div>
                  )}
                </li>
              );
            })}
          </ul>
        </section>
      )}

      <div className="snackbar-slot" aria-live="polite">
        {snack && (
          <div className="snackbar" key={snack.key} role="status">
            <span className="snackbar__icon snackbar__icon--error">
              <ErrorIcon size={22} />
            </span>
            <span className="snackbar__text">{snack.text}</span>
            {snack.action && (
              <button
                type="button"
                className="snackbar__action"
                onClick={() => {
                  const run = snack.action!.run;
                  setSnack(null);
                  run();
                }}
              >
                {snack.action.label}
              </button>
            )}
          </div>
        )}
      </div>
    </>
  );
}
