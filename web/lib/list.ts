/** Общее для онлайн-списка (сервер и браузер). Контракт: vault → design/data-contract.md */

export type ListItem = {
  id: string;
  page_id: string;
  text: string;
  done: boolean;
  author_name: string | null;
  created_at: string;
};

export const ITEM_COLUMNS = "id, page_id, text, done, author_name, created_at";
export const MAX_ITEM_LENGTH = 300;
export const MAX_NAME_LENGTH = 40;

/** Новые сверху (как на сайте); при равном времени — по id, чтобы порядок не прыгал. */
export function sortItems(items: ListItem[]): ListItem[] {
  return [...items].sort((a, b) =>
    a.created_at === b.created_at ? (a.id < b.id ? 1 : -1) : a.created_at < b.created_at ? 1 : -1,
  );
}

/** «только что» / «5 мин» / «2 ч» / «16 дек». */
export function relativeTime(iso: string, now: number): string {
  const t = new Date(iso).getTime();
  if (Number.isNaN(t)) return "";
  const s = Math.max(0, (now - t) / 1000);
  if (s < 60) return "только что";
  if (s < 3600) return `${Math.floor(s / 60)} мин`;
  if (s < 86400) return `${Math.floor(s / 3600)} ч`;
  return new Intl.DateTimeFormat("ru-RU", { day: "numeric", month: "short", timeZone: "Asia/Bishkek" })
    .format(new Date(t))
    .replace(/\.$/, "");
}

/** Уникальные имена авторов, самые новые первыми. */
export function participants(items: ListItem[]): string[] {
  const seen = new Set<string>();
  const out: string[] = [];
  for (const it of sortItems(items)) {
    const name = it.author_name?.trim();
    if (name && !seen.has(name.toLowerCase())) {
      seen.add(name.toLowerCase());
      out.push(name);
    }
  }
  return out;
}

/** «Айгерим» · «Айгерим и Темир» · «Айгерим, Темир и Аня» · «Айгерим, Темир и ещё 3». */
export function participantsText(names: string[]): string {
  if (names.length <= 1) return names[0] ?? "";
  if (names.length === 2) return `${names[0]} и ${names[1]}`;
  if (names.length === 3) return `${names[0]}, ${names[1]} и ${names[2]}`;
  return `${names[0]}, ${names[1]} и ещё ${names.length - 2}`;
}

export function initial(name: string): string {
  return Array.from(name.trim())[0]?.toUpperCase() ?? "?";
}
