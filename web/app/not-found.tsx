import type { Metadata } from "next";
import { Footer } from "@/components/Footer";
import { NotFoundCard } from "@/components/StateCard";

export const metadata: Metadata = { title: "Такой страницы нет · SpotNote" };

// D1 · 6 404: get_page вернул 0 строк, slug не [a-z0-9]{8} или неизвестный адрес.
export default function NotFound() {
  return (
    <main className="wrap">
      <NotFoundCard />
      <Footer />
    </main>
  );
}
