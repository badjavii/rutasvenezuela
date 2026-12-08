// Íconos de trazo del prototipo (24×24). Solo los que usa la base; cada vista puede
// agregar los suyos aquí.

export type IconName =
  | "search"
  | "sort"
  | "sort-asc"
  | "sort-desc"
  | "flag"
  | "map"
  | "pin"
  | "cube"
  | "road"
  | "route"
  | "users"
  | "x"
  | "plus"
  | "chevron-left"
  | "chevron-right"
  | "alert"
  | "info"
  | "lock"
  | "check"
  | "clock"
  | "gauge"
  | "star"
  | "arrow-right"
  | "trash"
  | "pencil"
  | "store"
  | "bus"
  | "tag"
  | "shield"
  | "walk"
  | "sun"
  | "check-circle"
  | "calendar";

function IconPaths({ name }: { name: IconName }) {
  switch (name) {
    case "search":
      return (
        <>
          <circle cx="11" cy="11" r="7" />
          <path d="M20 20l-4-4" />
        </>
      );
    case "sort":
      return <path d="M7 15l5 5 5-5M7 9l5-5 5 5" />;
    case "sort-asc":
      return <path d="M7 14l5-5 5 5" />;
    case "sort-desc":
      return <path d="M7 10l5 5 5-5" />;
    case "flag":
      return <path d="M5 21V4M5 4h11l-2 4 2 4H5" />;
    case "map":
      return <path d="M9 4 3 6v14l6-2 6 2 6-2V4l-6 2zM9 4v14M15 6v14" />;
    case "pin":
      return (
        <>
          <path d="M12 21s-7-6.2-7-11.5A7 7 0 0 1 19 9.5C19 14.8 12 21 12 21z" />
          <circle cx="12" cy="9.5" r="2.5" />
        </>
      );
    case "cube":
      return <path d="M12 3l8 4.5v9L12 21l-8-4.5v-9zM4 7.5l8 4.5 8-4.5M12 12v9" />;
    case "road":
      return <path d="M6 21 9 3M18 21 15 3M12 5v2.5M12 10.5v3M12 16.5V19" />;
    case "route":
      return (
        <>
          <circle cx="6" cy="19" r="2" />
          <circle cx="18" cy="5" r="2" />
          <path d="M8 19h8.5a3.5 3.5 0 0 0 0-7h-9a3.5 3.5 0 0 1 0-7H16" />
        </>
      );
    case "users":
      return (
        <>
          <circle cx="9" cy="8" r="3.2" />
          <path d="M3 20c0-3.3 2.7-6 6-6s6 2.7 6 6M16 4.6a3.2 3.2 0 0 1 0 6.3M21 20c0-2.6-1.6-4.9-4-5.7" />
        </>
      );
    case "x":
      return <path d="M6 6l12 12M18 6 6 18" />;
    case "plus":
      return <path d="M12 5v14M5 12h14" />;
    case "chevron-left":
      return <path d="M15 6l-6 6 6 6" />;
    case "chevron-right":
      return <path d="M9 6l6 6-6 6" />;
    case "alert":
      return <path d="M10.3 4.2 2.6 18a2 2 0 0 0 1.7 3h15.4a2 2 0 0 0 1.7-3L13.7 4.2a2 2 0 0 0-3.4 0zM12 10v4M12 17.5h.01" />;
    case "info":
      return (
        <>
          <circle cx="12" cy="12" r="9" />
          <path d="M12 11v5M12 8h.01" />
        </>
      );
    case "lock":
      return (
        <>
          <rect x="5" y="11" width="14" height="10" rx="2" />
          <path d="M8 11V7a4 4 0 0 1 8 0v4" />
        </>
      );
    case "check":
      return <path d="M5 12.5l4.5 4.5L19 7" />;
    case "clock":
      return (
        <>
          <circle cx="12" cy="12" r="9" />
          <path d="M12 7v5l3 2" />
        </>
      );
    case "gauge":
      return (
        <>
          <path d="M4 17a8 8 0 1 1 16 0" />
          <path d="M12 17l-3.5-5" />
          <circle cx="12" cy="17" r="1" />
        </>
      );
    case "star":
      return <path d="M12 3.5l2.6 5.3 5.9.9-4.3 4.1 1 5.8L12 16.9l-5.2 2.7 1-5.8-4.3-4.1 5.9-.9z" />;
    case "arrow-right":
      return <path d="M5 12h14M13 6l6 6-6 6" />;
    case "trash":
      return <path d="M4 7h16M9 7V4h6v3M6 7l1 13h10l1-13M10 11v6M14 11v6" />;
    case "pencil":
      return <path d="M4 20h4L19 9l-4-4L4 16zM13.5 6.5l4 4" />;
    case "store":
      return <path d="M4 9.5 5.5 4h13L20 9.5M4 9.5h16M4 9.5a2.7 2.7 0 0 0 5.3 0 2.7 2.7 0 0 0 5.4 0 2.7 2.7 0 0 0 5.3 0M5.5 12v8h13v-8M10 20v-5h4v5" />;
    case "bus":
      return (
        <>
          <rect x="5" y="3.5" width="14" height="14" rx="2.5" />
          <path d="M5 11h14M8 17.5V20M16 17.5V20M8.5 14.5h.01M15.5 14.5h.01" />
        </>
      );
    case "tag":
      return (
        <>
          <path d="M3.5 12.2V4.5a1 1 0 0 1 1-1h7.7l8.3 8.3a1.4 1.4 0 0 1 0 2l-6.7 6.7a1.4 1.4 0 0 1-2 0z" />
          <circle cx="8.5" cy="8.5" r="1.3" />
        </>
      );
    case "shield":
      return <path d="M12 3.5 5 6v5.5c0 4.3 3 7.6 7 9 4-1.4 7-4.7 7-9V6z" />;
    case "walk":
      return (
        <>
          <circle cx="13" cy="4.5" r="1.8" />
          <path d="M10 21l2-6.5-2.5-2.5 1-4.5 3 2.5 2.5 1M9.5 8 7 9.5 6 13M12 14.5l2.5 2V21" />
        </>
      );
    case "sun":
      return (
        <>
          <circle cx="12" cy="12" r="4" />
          <path d="M12 2.5v2M12 19.5v2M2.5 12h2M19.5 12h2M5.3 5.3l1.4 1.4M17.3 17.3l1.4 1.4M5.3 18.7l1.4-1.4M17.3 6.7l1.4-1.4" />
        </>
      );
    case "check-circle":
      return (
        <>
          <circle cx="12" cy="12" r="9" />
          <path d="M8 12.5l2.7 2.7L16 9.8" />
        </>
      );
    case "calendar":
      return (
        <>
          <rect x="4" y="5" width="16" height="15" rx="2" />
          <path d="M4 10h16M8.5 3v4M15.5 3v4" />
        </>
      );
  }
}

export function Icon({ name, size }: { name: IconName; size?: number }) {
  let pixels = 18;
  if (size !== undefined) {
    pixels = size;
  }
  return (
    <svg
      aria-hidden="true"
      viewBox="0 0 24 24"
      width={pixels}
      height={pixels}
      fill="none"
      stroke="currentColor"
      strokeWidth={1.6}
      strokeLinecap="round"
      strokeLinejoin="round"
      className="flex-none"
    >
      <IconPaths name={name} />
    </svg>
  );
}

export function Logo() {
  return (
    <span className="inline-flex items-center gap-2.5 text-[15px] font-semibold tracking-tight text-ink">
      <svg aria-hidden="true" viewBox="0 0 28 28" width={28} height={28}>
        <rect width="28" height="28" rx="8" fill="#1D5C4A" />
        <path d="M8 20.5c3.5 0 3.5-6 7-6s3-6 5.5-6" fill="none" stroke="#fff" strokeWidth="2" strokeLinecap="round" />
        <circle cx="8" cy="20.5" r="2.2" fill="#fff" />
        <circle cx="20.5" cy="8.5" r="2.2" fill="#E6EFEA" />
      </svg>
      RutasVenezuela
    </span>
  );
}
