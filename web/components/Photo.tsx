"use client";

import { useEffect, useRef, useState } from "react";

/**
 * Фото открытки. Пока картинка грузится, виден фон блока (#2C2C2E) — это скелет фото,
 * потом плавное появление за 200 мс. Без JS картинка видна сразу (см. <noscript> в layout).
 */
export function Photo({ src, alt }: { src: string; alt: string }) {
  const ref = useRef<HTMLImageElement>(null);
  const [loaded, setLoaded] = useState(false);
  const [failed, setFailed] = useState(false);

  // decode() ждёт загрузку и отклоняется только для битой картинки. Работает и когда
  // картинка загрузилась/упала ещё до гидрации (тогда onLoad/onError уже не придут).
  useEffect(() => {
    const img = ref.current;
    if (!img) return;
    let alive = true;
    img.decode().then(
      () => alive && setLoaded(true),
      () => alive && setFailed(true),
    );
    return () => {
      alive = false;
    };
  }, []);

  if (failed) return null; // битая ссылка → открытка как «без фото»

  return (
    <div className="photo">
      {/* eslint-disable-next-line @next/next/no-img-element */}
      <img
        ref={ref}
        className={loaded ? "photo__img is-loaded" : "photo__img"}
        src={src}
        alt={alt}
        loading="eager"
        fetchPriority="high"
        decoding="async"
      />
    </div>
  );
}
