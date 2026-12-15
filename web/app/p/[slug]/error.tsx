"use client";

import { useEffect } from "react";

// Показывается, если открытку не удалось загрузить (база недоступна, неверные ключи и т.п.).
// Подробности ошибки пишутся в лог сервера (Vercel → Logs), гостю — только понятный текст.
export default function CardError({ error }: { error: Error & { digest?: string } }) {
  useEffect(() => {
    console.error(error);
  }, [error]);

  return (
    <main className="wrap center">
      <h1 className="logo">Не получилось</h1>
      <p className="muted">
        Открытку сейчас не удалось загрузить. Попробуй обновить страницу через минуту.
      </p>
      <button className="pill" type="button" onClick={() => window.location.reload()}>
        Обновить
      </button>
      {error.digest && <p className="code">Код ошибки: {error.digest}</p>}
    </main>
  );
}
