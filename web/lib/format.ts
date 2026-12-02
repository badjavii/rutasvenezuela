// Formatos de pantalla en español de Venezuela. Solo presentan datos: no validan ni
// deciden nada del negocio.

const numberFormat = new Intl.NumberFormat("es-VE", { useGrouping: "always" });
const moneyFormat = new Intl.NumberFormat("es-VE", {
  minimumFractionDigits: 2,
  maximumFractionDigits: 2,
  useGrouping: "always",
});

const ratingFormat = new Intl.NumberFormat("es-VE", { minimumFractionDigits: 1, maximumFractionDigits: 1 });

export function formatNumber(value: number): string {
  return numberFormat.format(value);
}

export function formatBolivars(amount: number): string {
  return "Bs. " + moneyFormat.format(amount);
}

// duracion_estimada se guarda en minutos; la ruta dinámica puede dejarla en blanco.
export function formatDuration(minutes: number | null): string {
  if (minutes === null) {
    return "Sin dato";
  }
  const hours = Math.floor(minutes / 60);
  const rest = minutes % 60;
  if (hours === 0) {
    return rest + " min";
  }
  if (rest === 0) {
    return hours + " h";
  }
  return hours + " h " + rest + " min";
}

// Recibe la fecha como la devuelve PostgreSQL (AAAA-MM-DD, con hora opcional).
export function formatDate(isoDate: string): string {
  const year = isoDate.slice(0, 4);
  const month = isoDate.slice(5, 7);
  const day = isoDate.slice(8, 10);
  return day + "/" + month + "/" + year;
}

// Recibe una hora HH:MM o HH:MM:SS y la muestra con a. m. o p. m.
export function formatTime(time: string): string {
  const hours = Number(time.slice(0, 2));
  const minutes = time.slice(3, 5);
  let suffix = "a. m.";
  if (hours >= 12) {
    suffix = "p. m.";
  }
  let displayHours = hours % 12;
  if (displayHours === 0) {
    displayHours = 12;
  }
  return displayHours + ":" + minutes + " " + suffix;
}

// Promedio de las evaluaciones de una ruta o un hito; null si nadie la ha evaluado.
export function formatRating(average: number | null): string {
  if (average === null) {
    return "Sin evaluaciones";
  }
  return ratingFormat.format(average);
}

const kilometerFormat = new Intl.NumberFormat("es-VE", { maximumFractionDigits: 1 });
const percentFormat = new Intl.NumberFormat("es-VE", { minimumFractionDigits: 1, maximumFractionDigits: 1 });

// Distancia en metros, como la calcula el gestor (HU-04): metros enteros y, desde un
// kilómetro, kilómetros con un decimal.
export function formatDistance(meters: number): string {
  const rounded = Math.round(meters);
  if (rounded < 1000) {
    return formatNumber(rounded) + " m";
  }
  return kilometerFormat.format(meters / 1000) + " km";
}

// Proporción entre 0 y 1 (por ejemplo, la parte de los recorridos que pasó por un hito).
export function formatPercent(ratio: number): string {
  return percentFormat.format(ratio * 100) + " %";
}

// Recibe un TIMESTAMP de PostgreSQL (AAAA-MM-DD HH:MM[:SS], con espacio o T).
export function formatDateTime(timestamp: string): string {
  return formatDate(timestamp) + " " + formatTime(timestamp.slice(11, 16));
}

function twoDigits(value: number): string {
  return String(value).padStart(2, "0");
}

// Tiempo transcurrido de un recorrido en curso, en H:MM:SS.
export function formatElapsed(milliseconds: number): string {
  const seconds = Math.max(0, Math.floor(milliseconds / 1000));
  const hours = Math.floor(seconds / 3600);
  const minutes = Math.floor((seconds % 3600) / 60);
  return hours + ":" + twoDigits(minutes) + ":" + twoDigits(seconds % 60);
}
