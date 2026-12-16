"use client";

import { useEffect, useRef, useState } from "react";
import { CheckIcon, CopyIcon, WarningIcon } from "./icons";

type Snack = { kind: "ok" | "manual"; key: number } | null;

/**
 * Кнопка «Скопировать пароль» (D2 · 2): ~2 с «Скопировано», снэкбар 3 с.
 * Если буфер обмена недоступен — выделяем пароль и просим скопировать вручную.
 */
export function CopyPassword({ password, targetId }: { password: string; targetId: string }) {
  const [copied, setCopied] = useState(false);
  const [snack, setSnack] = useState<Snack>(null);
  const timers = useRef<number[]>([]);

  useEffect(() => () => timers.current.forEach(clearTimeout), []);

  function later(fn: () => void, ms: number) {
    timers.current.push(window.setTimeout(fn, ms));
  }

  async function copy() {
    let ok = false;
    try {
      if (navigator.clipboard?.writeText) {
        await navigator.clipboard.writeText(password);
        ok = true;
      }
    } catch {
      ok = false;
    }

    if (ok) {
      setCopied(true);
      later(() => setCopied(false), 2000);
    } else {
      const el = document.getElementById(targetId);
      const sel = window.getSelection();
      if (el && sel) sel.selectAllChildren(el);
    }
    const key = Date.now();
    setSnack({ kind: ok ? "ok" : "manual", key });
    later(() => setSnack((s) => (s?.key === key ? null : s)), 3000);
  }

  return (
    <>
      <button className="btn btn--primary wifi-copy" type="button" onClick={copy}>
        {copied ? <CheckIcon size={19} /> : <CopyIcon size={19} />}
        {copied ? "Скопировано" : "Скопировать пароль"}
      </button>
      <div className="snackbar-slot" aria-live="polite">
        {snack && (
          <div className="snackbar" key={snack.key} role="status">
            {snack.kind === "ok" ? (
              <span className="snackbar__icon snackbar__icon--ok">
                <CheckIcon size={16} />
              </span>
            ) : (
              <span className="snackbar__icon snackbar__icon--warn">
                <WarningIcon size={22} />
              </span>
            )}
            {snack.kind === "ok" ? "Пароль скопирован" : "Скопируйте вручную"}
          </div>
        )}
      </div>
    </>
  );
}
