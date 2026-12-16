import { Footer } from "./Footer";
import { LiveList } from "./LiveList";
import { getListItems, type Page } from "@/lib/pages";

/** D3 — онлайн-список. Пункты приходят в HTML сразу (SSR), дальше — Realtime в браузере. */
export async function ListView({ page }: { page: Page & { id: string } }) {
  const items = await getListItems(page.id);
  return (
    <main className="wrap wrap--list">
      <LiveList
        pageId={page.id}
        title={page.title?.trim() || "Список"}
        canEdit={page.allow_guest_edit}
        initialItems={items}
      />
      <Footer />
    </main>
  );
}
