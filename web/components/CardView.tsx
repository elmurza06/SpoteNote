import { Footer } from "./Footer";
import { Photo } from "./Photo";
import { formatDate, safeImageUrl, type Page } from "@/lib/pages";

export const FORMAT_LABEL: Record<string, string> = {
  card: "Открытка",
  wifi: "Wi-Fi",
  list: "Список",
  links: "Ссылки",
  gallery: "Галерея",
  video: "Видео",
};

/** D1 · 1 Основное / 2 Без фото / 3 Длинный текст. */
export function CardView({ page }: { page: Page }) {
  const image = safeImageUrl(page.image_url);
  const title = page.title?.trim();
  const body = page.body?.trim() ? page.body : null;
  const date = formatDate(page.created_at);

  return (
    <main className="wrap">
      <article className={image ? "card" : "card card--centered"}>
        {image && <Photo src={image} alt={title ?? ""} />}
        <div className={image ? "content" : "content content--no-photo"}>
          <p className="label">{FORMAT_LABEL[page.format] ?? "SpotNote"}</p>
          {title && <h1 className="title">{title}</h1>}
          {body && <p className="body">{body}</p>}
          {date && (
            <p className="meta">
              <time dateTime={page.created_at}>{date}</time>
            </p>
          )}
        </div>
      </article>
      <Footer />
    </main>
  );
}
