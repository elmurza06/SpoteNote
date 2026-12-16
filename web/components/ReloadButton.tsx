"use client";

export function ReloadButton({
  className,
  children,
}: {
  className: string;
  children: React.ReactNode;
}) {
  return (
    <button className={className} type="button" onClick={() => window.location.reload()}>
      {children}
    </button>
  );
}
