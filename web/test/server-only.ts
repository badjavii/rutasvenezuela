// En Next.js, el paquete server-only impide importar un módulo del servidor desde el
// navegador. Vitest corre en Node, fuera de Next.js: este módulo vacío lo reemplaza
// en las pruebas (vitest.config.mts).
export {};
