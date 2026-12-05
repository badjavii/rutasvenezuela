/**
 * @file attempt-limiter.ts
 * @author Sebastián Armas
 * @brief Límite de intentos fallidos de inicio de sesión por identificador.
 * @note Vive en la memoria del proceso: alcanza para una instancia, como en la
 * defensa local. Con varias instancias, cada una cuenta sus propios fallos.
 */
import "server-only";

export interface AttemptLimiter {
  isBlocked(key: string, now: number): boolean;
  recordFailure(key: string, now: number): void;
  reset(key: string): void;
}

/**
 * Crea un limitador: tras maxFailures fallos dentro de windowMs, bloquea la clave.
 */
export function createAttemptLimiter(maxFailures: number, windowMs: number): AttemptLimiter {
  const failures = new Map<string, number[]>();

  function recent(key: string, now: number): number[] {
    const kept: number[] = [];
    for (const time of failures.get(key) ?? []) {
      if (now - time < windowMs) {
        kept.push(time);
      }
    }
    if (kept.length === 0) {
      failures.delete(key);
    } else {
      failures.set(key, kept);
    }
    return kept;
  }

  function isBlocked(key: string, now: number): boolean {
    return recent(key, now).length >= maxFailures;
  }

  function recordFailure(key: string, now: number): void {
    const kept = recent(key, now);
    kept.push(now);
    failures.set(key, kept);
  }

  function reset(key: string): void {
    failures.delete(key);
  }

  return { isBlocked: isBlocked, recordFailure: recordFailure, reset: reset };
}

// Cinco fallos en quince minutos por tipo e identificador.
export const signInLimiter = createAttemptLimiter(5, 15 * 60 * 1000);
