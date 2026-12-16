import QRCode from "qrcode";

/** Поля Wi-Fi из pages.data (контракт: vault → design/data-contract.md). */
export type Wifi = {
  ssid: string;
  password: string | null;
  security: "WPA" | "WEP" | "nopass";
  hidden: boolean;
  open: boolean; // nopass или пустой пароль
};

/** data → Wifi или null, если ssid нет (тогда страница покажется как обычная открытка). */
export function parseWifi(data: Record<string, unknown>): Wifi | null {
  const ssid = typeof data.ssid === "string" ? data.ssid : "";
  if (!ssid) return null;
  const password = typeof data.password === "string" && data.password !== "" ? data.password : null;
  const security = data.security === "WEP" || data.security === "nopass" ? data.security : "WPA";
  const open = security === "nopass" || password === null;
  return { ssid, password: open ? null : password, security: open ? "nopass" : security, hidden: data.hidden === true, open };
}

/** Экранирование для WIFI: — обратный слэш перед \ ; , : " */
function esc(value: string): string {
  return value.replace(/([\\;,:"])/g, "\\$1");
}

/** Строка для QR: WIFI:T:WPA;S:<ssid>;P:<pass>;H:false;; (при nopass без P:). */
export function wifiQrString(w: Wifi): string {
  const parts = [`T:${w.security}`, `S:${esc(w.ssid)}`];
  if (!w.open && w.password) parts.push(`P:${esc(w.password)}`);
  parts.push(`H:${w.hidden ? "true" : "false"}`);
  return `WIFI:${parts.join(";")};;`;
}

/** QR в SVG на сервере, без внешних сервисов. */
export async function wifiQrSvg(w: Wifi): Promise<string> {
  return QRCode.toString(wifiQrString(w), {
    type: "svg",
    errorCorrectionLevel: "M",
    margin: 0,
    color: { dark: "#0E0E10", light: "#FFFFFF" },
  });
}
