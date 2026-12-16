import Link from "next/link";
import { Mark } from "./icons";

/** Подвал всех страниц: знак + «SpotNote», прижат вниз (margin-top: auto). */
export function Footer() {
  return (
    <footer className="footer">
      <Link className="footer__link" href="/">
        <Mark size={20} />
        <span>SpotNote</span>
      </Link>
    </footer>
  );
}
