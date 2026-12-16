// Иконки Material Symbols Rounded (Apache 2.0) и знак SpotNote — инлайн SVG, без загрузки из сети.

type IconProps = { size: number; className?: string };

function Icon({ size, className, d }: IconProps & { d: string }) {
  return (
    <svg
      className={className}
      width={size}
      height={size}
      viewBox="0 -960 960 960"
      fill="currentColor"
      aria-hidden="true"
      focusable="false"
    >
      <path d={d} />
    </svg>
  );
}

export const WifiOffIcon = (p: IconProps) => (
  <Icon
    {...p}
    d="M762-84 414-434q-31 7-59.5 19T301-386q-21 14-46.5 14.5T212-389q-18-18-16.5-43.5T217-473q23-17 48.5-31t52.5-26l-90-90q-26 14-50.5 29.5T130-557q-20 16-45.5 16T42-559q-18-18-17-43t21-41q22-18 45-34.5t49-30.5l-56-56q-11-11-11-28t11-28q11-11 28-11t28 11l679 679q12 12 12 28.5T819-84q-12 11-28.5 11.5T762-84Zm-282-36q-42 0-71-29.5T380-220q0-42 29-71t71-29q42 0 71 29t29 71q0 41-29 70.5T480-120Zm273-275q-16 16-37.5 15.5T678-396l-10-10-10-10-96-96q-13-13-5-27t28-9q45 11 85.5 31t75.5 47q18 14 20.5 36.5T753-395Zm165-164q-17 18-42 18.5T831-556q-72-59-161.5-91.5T480-680q-21 0-40.5 1.5T400-674q-25 4-45-10.5T331-724q-4-25 11-45t40-24q24-4 48.5-5.5T480-800q125 0 235.5 41.5T914-644q20 17 21 42t-17 43Z"
  />
);

export const LinkOffIcon = (p: IconProps) => (
  <Icon
    {...p}
    d="m625-449-71-71h46q17 0 28.5 11.5T640-480q0 10-4 18t-11 13ZM820-84q-11 11-28 11t-28-11L84-764q-11-11-11-28t11-28q11-11 28-11t28 11l680 680q11 11 11 28t-11 28ZM280-280q-83 0-141.5-58.5T80-480q0-69 42-123t108-71l74 74h-24q-50 0-85 35t-35 85q0 50 35 85t85 35h120q17 0 28.5 11.5T440-320q0 17-11.5 28.5T400-280H280Zm80-160q-17 0-28.5-11.5T320-480q0-17 11.5-28.5T360-520h25l79 80H360Zm380 112q-9-14-6.5-30t16.5-25q23-17 36.5-42t13.5-55q0-50-35-85t-85-35H560q-17 0-28.5-11.5T520-640q0-17 11.5-28.5T560-680h120q83 0 141.5 58.5T880-480q0 49-22.5 91.5T795-318q-14 9-30 6.5T740-328Z"
  />
);

export const RefreshIcon = (p: IconProps) => (
  <Icon
    {...p}
    d="M480-160q-134 0-227-93t-93-227q0-134 93-227t227-93q69 0 132 28.5T720-690v-70q0-17 11.5-28.5T760-800q17 0 28.5 11.5T800-760v200q0 17-11.5 28.5T760-520H560q-17 0-28.5-11.5T520-560q0-17 11.5-28.5T560-600h128q-32-56-87.5-88T480-720q-100 0-170 70t-70 170q0 100 70 170t170 70q68 0 124.5-34.5T692-367q8-14 22.5-19.5t29.5-.5q16 5 23 21t-1 30q-41 80-117 128t-169 48Z"
  />
);

/**
 * Знак SpotNote из assets/brand/logo_source.svg (заметка + точка NFC),
 * обе заливки — currentColor, вырезы — цветом фона.
 */
export function Mark({ size }: { size: number }) {
  return (
    <svg width={size} height={size} viewBox="170 150 700 720" aria-hidden="true" focusable="false">
      <rect x="206.6" y="344.6" width="432.4" height="515.2" rx="88.3" fill="currentColor" />
      <rect x="280.2" y="519.4" width="276" height="44.2" rx="22.1" fill="var(--bg)" />
      <rect x="280.2" y="611.4" width="331.2" height="44.2" rx="22.1" fill="var(--bg)" />
      <rect x="280.2" y="703.4" width="211.6" height="44.2" rx="22.1" fill="var(--bg)" />
      <circle cx="637.1" cy="344.6" r="138" fill="var(--bg)" />
      <circle cx="637.1" cy="344.6" r="95.7" fill="currentColor" />
      <path
        d="M 637.1 164.2 A 180.3 180.3 0 0 1 817.4 344.6"
        fill="none"
        stroke="currentColor"
        strokeWidth="33.1"
        strokeLinecap="round"
        opacity="0.55"
      />
    </svg>
  );
}
