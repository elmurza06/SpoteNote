import Link from "next/link";

export default function NotFound() {
  return (
    <main className="wrap center">
      <h1 className="logo">404</h1>
      <p className="muted">Такой открытки нет или ссылка устарела.</p>
      <Link className="pill" href="/">
        SpotNote
      </Link>
    </main>
  );
}
