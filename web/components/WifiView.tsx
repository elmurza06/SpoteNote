import { Footer } from "./Footer";
import { CopyPassword } from "./CopyPassword";
import { LockOpenIcon, WifiIcon } from "./icons";
import { wifiQrSvg, type Wifi } from "@/lib/wifi";

/** D2 · 1 Основное / 3 Открытая сеть. «2 Скопировано» — в CopyPassword. */
export async function WifiView({ title, wifi }: { title: string | null; wifi: Wifi }) {
  const qr = await wifiQrSvg(wifi);
  const steps = wifi.open
    ? [
        "Откройте Настройки → Wi-Fi",
        wifi.hidden ? "Добавьте сеть вручную по имени выше" : "Выберите сеть — и всё",
      ]
    : [
        "Скопируйте пароль",
        "Откройте Настройки → Wi-Fi",
        wifi.hidden ? "Добавьте сеть вручную: имя и пароль выше" : "Выберите сеть и вставьте пароль",
      ];

  return (
    <main className="wrap wrap--wifi">
      <header className="wifi-header">
        <div className="icon-circle icon-circle--success">
          <WifiIcon size={28} />
        </div>
        <p className="label wifi-header__label">Wi-Fi</p>
        <h1 className="title wifi-header__title">{title?.trim() || "Wi-Fi"}</h1>
      </header>

      <section className="card wifi-creds" aria-label="Данные сети">
        <div className="wifi-row">
          <p className="label">Сеть</p>
          <p className="mono-value">{wifi.ssid}</p>
        </div>

        {wifi.open ? (
          <p className="wifi-open-note">
            <LockOpenIcon size={18} />
            Открытая сеть — пароль не нужен
          </p>
        ) : (
          <>
            <hr className="divider" />
            <div className="wifi-row">
              <div className="wifi-row__head">
                <p className="label">Пароль</p>
                <span className="badge">{wifi.security}</span>
              </div>
              <p className="mono-value" id="wifi-password">
                {wifi.password}
              </p>
            </div>
            <CopyPassword password={wifi.password ?? ""} targetId="wifi-password" />
          </>
        )}
      </section>

      <section className="card wifi-qr">
        <div
          className="qr-box"
          role="img"
          aria-label={`QR-код для подключения к сети ${wifi.ssid}`}
          dangerouslySetInnerHTML={{ __html: qr }}
        />
        <div>
          <p className="wifi-qr__title">{wifi.open ? "Через камеру" : "Или через камеру"}</p>
          <p className="wifi-qr__text">
            Наведите камеру другого телефона на QR — он сам предложит подключиться
          </p>
        </div>
      </section>

      <section className="steps" aria-label="Как подключиться">
        <p className="label">Как подключиться</p>
        <ol className="steps__list">
          {steps.map((s, i) => (
            <li className="step" key={s}>
              <span className="step__num">{i + 1}</span>
              <span>{s}</span>
            </li>
          ))}
        </ol>
      </section>

      <Footer />
    </main>
  );
}
