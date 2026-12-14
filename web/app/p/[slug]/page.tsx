import type { Metadata } from "next";
import { notFound } from "next/navigation";
import { getPage, safeImageUrl } from "@/lib/pages";

// Страница кешируется на CDN Vercel и обновляется не чаще раза в минуту:
// после касания метки открытка приходит из кеша, без похода в базу.
export const revalidate = 60;

// Пустой список = ни одна страница не собирается заранее, каждая кешируется (ISR)
// при первом открытии. Неизвестный slug тоже кешируется как 404 на ту же минуту.
export async function generateStaticParams() {
  return [];
}

type Props = { params: Promise<{ slug: string }> };

export async function generateMetadata({ params }: Props): Promise<Metadata> {
  const { slug } = await params;
  const page = await getPage(slug);
  if (!page) return { title: "Не найдено · SpotNote" };
  const title = page.title?.trim() || "Открытка";
  const image = safeImageUrl(page.image_url);
  return {
    title: `${title} · SpotNote`,
    description: page.body?.slice(0, 160) || "Открытка SpotNote",
    robots: { index: false, follow: false },
    openGraph: { title, images: image ? [image] : undefined },
  };
}

export default async function CardPage({ params }: Props) {
  const { slug } = await params;
  const page = await getPage(slug);
  if (!page) notFound();

  const image = safeImageUrl(page.image_url);

  return (
    <main className="wrap">
      <article className="card">
        {image && (
          // eslint-disable-next-line @next/next/no-img-element
          <img
            className="photo"
            src={image}
            alt={page.title ?? ""}
            loading="eager"
            fetchPriority="high"
            decoding="async"
          />
        )}
        <div className="content">
          {page.title && <h1 className="title">{page.title}</h1>}
          {page.body && <p className="body">{page.body}</p>}
        </div>
      </article>
      <footer className="footer">SpotNote</footer>
    </main>
  );
}
