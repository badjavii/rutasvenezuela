# Documentación del código fuente

Estándar aprobado por Javier el 4 de diciembre de 2026. Se integra en SDD y aplica a las tres capas, pruebas y scripts de los tres responsables. El objetivo es que el código pueda leerse y defenderse sin deducir la intención a partir de instrucciones aisladas. Los comentarios están en español; los nombres y la lógica conservan sus convenciones actuales.

## 1. Tres niveles

- Archivo: encabezado con `@file`, responsable original (`@author`), `@brief`, propósito, spec y alcance.
- Objeto: bloque `/** ... */` inspirado en Doxygen (SQL) y JSDoc (TypeScript). Documentar el contrato, no repetir sintaxis.
- Interior: comentarios de intención antes de etapas relevantes, especialmente autorización, bloqueo, lectura, escritura, validación y dependencias. Separar grupos con `-- ---` en SQL o comentarios equivalentes en TS; encabezados con `====`.

## 2. Etiquetas

| Etiqueta | Aplicación |
|---|---|
| @file, @author, @brief | Identificación de archivo y responsabilidad original |
| @details | Comportamiento que no sea evidente |
| @param[in], @param[out], @param[in,out] | Dirección y significado de parámetros SQL |
| @param | Parámetro TS (sin repetir tipo) |
| @return / @returns | Resultado SQL / TypeScript, respectivamente |
| @pre, @post | Condiciones comprobadas o exigidas |
| @throws | SQLSTATE o error que realmente puede ocurrir |
| @see, @note, @warning | Dependencia, precisión o riesgo |
| @hu, @rr | Trazabilidad propia del proyecto; únicamente códigos comprobados |
| @security | Identidad, privilegios, pertenencia, competencia y frontera de confianza |
| @transaction | Alcance transaccional, bloqueos o efectos de rollback |

No exigir todas las etiquetas en rutinas triviales. No inventar garantías, HU/RR, resultados, autorizaciones ni pruebas. Las etiquetas propias son legibles por humanos; no se afirma compatibilidad automática con generadores. Conservar declaraciones `use client` y `use server` en su posición original.

## 3. Ejemplo SQL

```sql
-- ------------------------------------------------------------
-- Cierre de incidencias
-- ------------------------------------------------------------
/**
 * @brief Resuelve una incidencia activa con autorización territorial.
 * @param[in] p_reporte Número del reporte.
 * @pre Funcionario autenticado y competente.
 * @post Registra el cierre y actualiza el estado de la incidencia.
 * @throws P0002 Si no existe; 42501 si no está autorizado.
 * @throws 23514 Si la incidencia no está activa.
 * @security fn_funcionario_competente verifica identidad y competencia.
 * @transaction Transacción del invocador; bloqueo FOR NO KEY UPDATE.
 * @hu HU-37
 * @rr RR-89, RR-90, RR-91, RR-93
 */
CREATE PROCEDURE sp_cerrar_incidencia(p_reporte INTEGER)
-- ... firma y configuración existentes ...
-- Dentro de BEGIN:
-- Recuperar y bloquear el reporte antes de decidir el cierre.
-- Verificar la competencia del funcionario autenticado.
-- Registrar el cierre y actualizar el estado y la fecha.
-- Comprobar la integridad final.
```

En CREATE TABLE separar atributos y restricciones de tabla con una línea vacía. Conservar NOT NULL e IDENTITY inline; no mover restricciones ni cambiar tipos en un PR documental. Explicar FK origen/destino y acciones referenciales reales. En 04_seguridad explicar a qué rol se concede cada conjunto de permisos y qué alcance tiene. Los archivos pendientes solo declaran que están pendientes; no acreditan implementación.

## 4. Ejemplo TypeScript

```ts
/**
 * Registra un estado mediante una rutina del gestor.
 * @param session - Contexto de sesión previamente validado por el servidor.
 * @param name - Nombre del estado.
 * @returns Promesa que finaliza cuando termina la operación.
 * @see sp_registrar_estado
 * @security El gestor comprueba la autorización; la función no autentica por sí misma.
 */
export async function createState(session: Session, name: string): Promise<void> {
  // Invocar el procedimiento con parámetros enlazados.
  await callProcedure(session, "CALL rutasvzla.sp_registrar_estado($1)", [name]);
}
```

En presentación documentar props, eventos y bloques JSX cuando aporten contexto (usar `{/* ... */}` dentro de JSX). No duplicar tipos ni comentar cada importación, asignación o elemento visual. Las muestras indican expresamente que no persisten datos ni autentican usuarios.

## 5. Pruebas y revisión

Identificar caso, condiciones, preparación/ejecución/verificación (AAA) y resultado esperado. No confundir una prueba unitaria con una integración SQL o prueba de concurrencia. En refactor documental no se exige RED ficticio: comprobar que solo cambian comentarios/espacios, conservar autoría y ejecutar regresión SQL, web, documentación y Docker. Registrar evidencias en tasks/memory. En comportamiento nuevo sigue vigente RED-GREEN-refactor-regresión.

## 6. Fuentes

- [Doxygen: Documenting the code](https://www.doxygen.nl/manual/docblocks.html)
- [Doxygen C++ documentation](https://www.geeksforgeeks.org/cpp/doxygen-cpp-documentation/)
- [Oracle: How to write doc comments](https://www.oracle.com/java/technologies/javase/writing-doc-comments.html)
- [JSDoc](https://jsdoc.app/)

Se adopta la convención, no un generador automático de HTML ni una dependencia nueva.
