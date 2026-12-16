import { Mark } from "@/components/icons";

export default function Home() {
  return (
    <main className="wrap">
      <section className="home">
        <span className="home__mark">
          <Mark size={64} />
        </span>
        <h1 className="home__title">SpotNote</h1>
        <p className="state__text">
          Приложи телефон к метке SpotNote — откроется открытка, Wi-Fi или список. Приложение не
          нужно.
        </p>
      </section>
    </main>
  );
}
