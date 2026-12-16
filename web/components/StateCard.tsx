import Link from "next/link";
import { LinkOffIcon, RefreshIcon, WifiOffIcon } from "./icons";
import { ReloadButton } from "./ReloadButton";

/** Состояние «Ошибка» (D1 · 5): база или сеть не ответили. */
export function ErrorCard() {
  return (
    <section className="card card--state" role="alert">
      <div className="icon-circle icon-circle--danger">
        <WifiOffIcon size={34} />
      </div>
      <h1 className="state__title">Не удалось загрузить</h1>
      <p className="state__text">Похоже, пропал интернет. Проверьте связь и попробуйте снова.</p>
      <ReloadButton className="btn btn--primary">
        <RefreshIcon size={19} />
        Обновить
      </ReloadButton>
    </section>
  );
}

/** Состояние «404» (D1 · 6): такой страницы нет. */
export function NotFoundCard() {
  return (
    <section className="card card--state">
      <div className="icon-circle icon-circle--neutral">
        <LinkOffIcon size={32} />
      </div>
      <p className="label state__code">Ошибка 404</p>
      <h1 className="state__title state__title--after-code">Такой страницы нет</h1>
      <p className="state__text">
        Метка ведёт на страницу, которой нет. Возможно, её удалили или ссылка записана с ошибкой.
      </p>
      <Link className="btn btn--secondary" href="/">
        Что такое SpotNote
      </Link>
    </section>
  );
}
