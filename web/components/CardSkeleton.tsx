/** Состояние «Загрузка» (D1 · 4): серые плашки, без спиннеров. */
export function CardSkeleton() {
  return (
    <section className="card" aria-busy="true" aria-label="Загрузка открытки">
      <div className="sk sk-photo" />
      <div className="content">
        <div className="sk sk-label" />
        <div className="sk sk-title sk-title-1" />
        <div className="sk sk-title sk-title-2" />
        <div className="sk sk-line sk-line-1" />
        <div className="sk sk-line" />
        <div className="sk sk-line sk-line-3" />
      </div>
    </section>
  );
}
