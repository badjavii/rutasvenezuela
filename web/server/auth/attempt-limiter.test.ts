/**
 * @file attempt-limiter.test.ts
 * @author Sebastián Armas
 * @brief Límite de intentos fallidos de inicio de sesión.
 */
import { expect, it } from "vitest";
import { createAttemptLimiter } from "./attempt-limiter";

function blocksAfterFailures(): void {
  const limiter = createAttemptLimiter(3, 60000);
  for (let n = 0; n < 3; n++) {
    expect(limiter.isBlocked("visitante:V-1", 1000)).toBe(false);
    limiter.recordFailure("visitante:V-1", 1000);
  }
  expect(limiter.isBlocked("visitante:V-1", 1000)).toBe(true);
  expect(limiter.isBlocked("visitante:V-2", 1000)).toBe(false);
  expect(limiter.isBlocked("visitante:V-1", 61001)).toBe(false);
}
it("bloquea un identificador tras varios fallos y lo libera al pasar la ventana", blocksAfterFailures);

function successResets(): void {
  const limiter = createAttemptLimiter(2, 60000);
  limiter.recordFailure("guia:RTN", 0);
  limiter.reset("guia:RTN");
  limiter.recordFailure("guia:RTN", 0);
  expect(limiter.isBlocked("guia:RTN", 0)).toBe(false);
}
it("un inicio de sesión correcto borra los fallos", successResets);
