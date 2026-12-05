/**
 * @file verified-session.test.ts
 * @author Javier Otero
 * @brief El proveedor sin integrar debe fallar cerrado, nunca simular sesión.
 */
import {expect,it} from "vitest";
import {getVerifiedSession} from "./verified-session";
async function closed():Promise<void>{expect(await getVerifiedSession()).toBeNull();}
it("sin proveedor de autenticación no existe sesión válida",closed);
