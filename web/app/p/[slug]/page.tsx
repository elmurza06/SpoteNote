import type { Metadata } from "next";
import { notFound } from "next/navigation";
import { Footer } from "@/components/Footer";
import { Photo } from "@/components/Photo";
import { formatDate, getPage, safeImageUrl } from "@/lib/pages";

// Страница кешируется на CDN Vercel и обновляется не чаще раза в минуту:
// после касания метки открытка приходит из кеша, без похода в базу.
export const revalidate = 60;

// Пустой список = ни одна страница не собирается заранее, каждая кешируется (ISR)
// при первом открытии. Неизвестный slug тоже кешируется как 404 на ту же минуту.
export async function generateStaticParams() {
  return [];
}

const FORMAT_LABEL: Record<string, string> = {
  card: "Открытка",
  wifi: "Wi-Fi",
  list: "Список",
  links: "Ссылки",
  gallery: "Галерея",
  video: "Видео",
};

type Props = { params: Promise<{ slug: string }> };

export async function generateMetadata({ params }: Props): Promise<Metadata> {
  const { slug } = await params;
  const page = await getPage(slug);
  if (!page) return { title: "Такой страницы нет · SpotNote" };
  const title = page.title?.trim() || FORMAT_LABEL[page.format] || "SpotNote";
  const image = safeImageUrl(page.image_url);
  return {
    title: `${title} · SpotNote`,
    description: page.body?.slice(0, 160) || "Открытка SpotNote",
    robots: { index: false, follow: false },
    openGraph: { title, images: image ? [image] : undefined },
  };
}

// D1 · 1 Основное / 2 Без фото / 3 Длинный текст. Wi-Fi и список (F2, F3) пока
// показываются так же — только заголовок и текст; data (пароль) здесь не выводится.
export default async function CardPage({ params }: Props) {
  const { slug } = await params;
  const page = await getPage(slug);
  if (!page) notFound();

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
