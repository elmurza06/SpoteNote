"use client";

import { useEffect } from "react";
import { Footer } from "@/components/Footer";
import { ErrorCard } from "@/components/StateCard";

// D1 · 5 Ошибка: get_page упал (база/сеть), а не «0 строк». Подробности — только в лог.
// Ошибка не кешируется (ISR хранит только успешный рендер), «Обновить» снова идёт в базу.
export default function CardError({ error }: { error: Error & { digest?: string } }) {
  useEffect(() => {
    console.error("SpotNote: не удалось загрузить страницу", error.digest ?? "", error);
  }, [error]);

  return (
    <main className="wrap">
      <ErrorCard />
      <Footer />
    </main>
  );
}
