/**
 * @file protected-actions.test.ts
 * @author Javier Otero
 * @brief Comprueba la frontera de sesión y las invocaciones de las acciones reales.
 */
import {beforeEach,expect,it,vi} from "vitest";
import {getVerifiedSession} from "../db/verified-session";
import {createState} from "../repositories/territory";
import {createInstitution} from "../repositories/institutions";
import {reportIncident} from "../repositories/incidents";
import {saveTerritory,saveInstitution,reportIncidentAction} from "./operations";
import {INITIAL_FORM_STATE} from "@/lib/form-state";
import {revalidatePath} from "next/cache";
vi.mock("../db/verified-session");
vi.mock("../repositories/territory");
vi.mock("../repositories/institutions");
vi.mock("../repositories/incidents");
vi.mock("next/cache",cacheMock);
function cacheMock(){return {revalidatePath:vi.fn()};}
function reset():void {vi.resetAllMocks();}
beforeEach(reset);
function territoryForm():FormData {
  const d=new FormData();d.set("depth","1");d.set("nombre","Prueba");d.set("accountId","999");d.set("role","rol_administrador");return d;
}
async function missing():Promise<void>{
  vi.mocked(getVerifiedSession).mockResolvedValue(null);
  expect((await saveTerritory(INITIAL_FORM_STATE,territoryForm())).status).toBe("error");
  expect(createState).not.toHaveBeenCalled();
}
async function wrongRole():Promise<void>{
  vi.mocked(getVerifiedSession).mockResolvedValue({accountId:2,role:"rol_visitante"});
  expect((await saveTerritory(INITIAL_FORM_STATE,territoryForm())).status).toBe("error");
  expect(createState).not.toHaveBeenCalled();
}
async function authorized():Promise<void>{
  const session={accountId:1,role:"rol_administrador"} as const;
  vi.mocked(getVerifiedSession).mockResolvedValue(session);
  expect((await saveTerritory(INITIAL_FORM_STATE,territoryForm())).status).toBe("ok");
  expect(createState).toHaveBeenCalledWith(session,"Prueba");expect(revalidatePath).toHaveBeenCalled();
}
async function noPasswordLeak():Promise<void>{
  vi.mocked(getVerifiedSession).mockResolvedValue({accountId:1,role:"rol_administrador"});
  const d=new FormData();d.set("rif","DEMO");d.set("denominacion","Demo");d.set("nivel","municipal");d.set("enlace","Enlace");d.set("decreto","D");d.set("contrasena","test-only-password");d.append("municipio",JSON.stringify(["Miranda","Chacao"]));
  vi.mocked(createInstitution).mockRejectedValue({code:"23514",message:"Detalle privado"});
  const result=await saveInstitution(INITIAL_FORM_STATE,d);
  expect(result.status).toBe("error");expect(JSON.stringify(result)).not.toContain("test-only-password");expect(result.message).not.toContain("Detalle privado");
}
async function incident():Promise<void>{
  const session={accountId:3,role:"rol_visitante"} as const;
  vi.mocked(getVerifiedSession).mockResolvedValue(session);
  vi.mocked(reportIncident).mockResolvedValue(52);
  const d=new FormData();d.set("detected","2026-12-04T10:00");d.set("estimated","2026-12-08");d.set("severity","medio");d.set("narrative","Prueba");d.set("landmark",JSON.stringify(["Miranda","Chacao","Chacao","Hito"]));d.set("variant","funcionario");
  const result=await reportIncidentAction(INITIAL_FORM_STATE,d);
  expect(result.message).toContain("52");expect(reportIncident).toHaveBeenCalledWith(session,{detectedAt:"2026-12-04T10:00",estimatedDate:"2026-12-08",severity:"medio",narrative:"Prueba",landmark:{state:"Miranda",municipality:"Chacao",parish:"Chacao",name:"Hito"},segments:[]});
}
it("deniega sin sesión",missing);it("deniega rol incorrecto",wrongRole);it("usa únicamente la sesión verificada",authorized);it("no devuelve secretos ni detalles SQL",noPasswordLeak);it("reporta usando el rol de la sesión, no el formulario",incident);
