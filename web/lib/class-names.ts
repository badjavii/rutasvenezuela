// Une clases de Tailwind y descarta las condicionales que no aplican.
export function classNames(...parts: (string | false | null | undefined)[]): string {
  const kept: string[] = [];
  for (const part of parts) {
    if (typeof part === "string" && part !== "") {
      kept.push(part);
    }
  }
  return kept.join(" ");
}
