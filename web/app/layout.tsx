import type { Metadata, Viewport } from "next";
import "./globals.css";

export const metadata: Metadata = {
  title: "SpotNote",
  description: "Приложи телефон к метке — откроется открытка.",
};

export const viewport: Viewport = {
  width: "device-width",
  initialScale: 1,
  themeColor: "#0E0E10",
  viewportFit: "cover",
};

export default function RootLayout({ children }: { children: React.ReactNode }) {
  return (
    <html lang="ru">
      <body>
        {/* Без JS фото показывается сразу (иначе осталось бы прозрачным до гидрации). */}
        <noscript>
          <style>{".photo__img{opacity:1}"}</style>
        </noscript>
        {children}
      </body>
    </html>
  );
}
