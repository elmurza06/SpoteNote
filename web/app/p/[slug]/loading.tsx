import { CardSkeleton } from "@/components/CardSkeleton";
import { Footer } from "@/components/Footer";

// D1 · 4 Загрузка: показывается, пока сервер получает открытку из базы (первое открытие).
export default function Loading() {
  return (
    <main className="wrap">
      <CardSkeleton />
      <Footer />
    </main>
  );
}
