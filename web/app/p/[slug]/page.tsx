import type { Metadata } from "next";
import { notFound } from "next/navigation";
import { CardView, FORMAT_LABEL } from "@/components/CardView";
import { ListView } from "@/components/ListView";
import { WifiView } from "@/components/WifiView";
import { getPage, safeImageUrl } from "@/lib/pages";
import { parseWifi } from "@/lib/wifi";

// Страница кешируется на CDN Vercel и обновляется не чаще раза в минуту:
// после касания метки страница приходит из кеша, без похода в базу.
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
  if (!page) return { title: "Такой страницы нет · SpotNote" };
  const title = page.title?.trim() || FORMAT_LABEL[page.format] || "SpotNote";
  // Wi-Fi: в превью ссылки (мессенджеры) не должно попасть ничего из data, особенно пароль.
  if (page.format === "wifi") {
    return {
      title: `${title} · SpotNote`,
      description: "Подключение к Wi-Fi",
      robots: { index: false, follow: false },
      openGraph: { title, description: "Подключение к Wi-Fi" },
    };
  }
  if (page.format === "list") {
    const description = "Общий список — откройте и добавьте свой пункт";
    return {
      title: `${title} · SpotNote`,
      description,
      robots: { index: false, follow: false },
      openGraph: { title, description },
    };
  }
  const image = safeImageUrl(page.image_url);
  return {
    title: `${title} · SpotNote`,
    description: page.body?.slice(0, 160) || "Открытка SpotNote",
    robots: { index: false, follow: false },
    openGraph: { title, images: image ? [image] : undefined },
  };
}

export default async function SpotPage({ params }: Props) {
  const { slug } = await params;
  const page = await getPage(slug);
  if (!page) notFound();

  if (page.format === "wifi") {
    const wifi = parseWifi(page.data);
    if (wifi) return <WifiView title={page.title} wifi={wifi} />;
  }
  if (page.format === "list" && page.id) {
    return <ListView page={{ ...page, id: page.id }} />;
  }
  // card; wifi без ssid и list без id (схема B1 не запущена) — как открытка.
  return <CardView page={page} />;
}
