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
import {saveTerritory,saveInstitution,reportIncidentAction,saveCatalog} from "./operations";
import {updateLandmark} from "../repositories/heritage";
import {loadNearbyAnchors} from "../nearby-anchors";
import {lookupNearby} from "./nearby";
import {INITIAL_NEARBY} from "@/lib/nearby-state";
import {INITIAL_FORM_STATE} from "@/lib/form-state";
import {revalidatePath} from "next/cache";
vi.mock("../db/verified-session");
vi.mock("../repositories/territory");
vi.mock("../repositories/institutions");
vi.mock("../repositories/incidents");
vi.mock("../repositories/heritage");
vi.mock("../nearby-anchors");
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

/** @brief Una edición real no debe truncar los horarios al primero de ellos. */
function landmarkForm():FormData {
  const data=new FormData();
  data.set("tab","hitos");data.set("previous",JSON.stringify(["Miranda","Chacao","Chacao","Hito"]));
  data.set("territorio",JSON.stringify(["Miranda","Chacao","Chacao"]));data.set("nombre","Hito");data.set("descripcion","Descripción");
  data.set("libre","No");data.set("estado","disponible");data.set("latitud","10.5");data.set("longitud","-66.9");data.set("elevacion","900");
  data.set("horarios","lunes | 09:00 | 17:00\nmartes | 09:00 | 17:00");data.append("categorias","Museo");
  return data;
}
async function fullSchedules():Promise<void> {
  vi.mocked(getVerifiedSession).mockResolvedValue({accountId:1,role:"rol_administrador"});
  const result=await saveCatalog(INITIAL_FORM_STATE,landmarkForm());
  expect(result.status).toBe("ok");
  expect(updateLandmark).toHaveBeenCalledWith({accountId:1,role:"rol_administrador"},{state:"Miranda",municipality:"Chacao",parish:"Chacao",name:"Hito"},
    {key:{state:"Miranda",municipality:"Chacao",parish:"Chacao",name:"Hito"},description:"Descripción",freeAccess:false,status:"disponible",height:null,latitude:10.5,longitude:-66.9,elevation:900,
      categories:["Museo"],schedules:[{day:"lunes",opens:"09:00",closes:"17:00"},{day:"martes",opens:"09:00",closes:"17:00"}],segment:null});
}
async function missingSchedules():Promise<void> {
  vi.mocked(getVerifiedSession).mockResolvedValue({accountId:1,role:"rol_administrador"});
  const data=landmarkForm();data.delete("horarios");
  expect((await saveCatalog(INITIAL_FORM_STATE,data)).fieldErrors.horarios).toBeDefined();
  expect(updateLandmark).not.toHaveBeenCalled();
}
async function nearby():Promise<void> {
  const data=new FormData();data.set("latitude","10.5");data.set("longitude","-66.9");data.set("elevation","900");
  vi.mocked(getVerifiedSession).mockResolvedValue(null);
  expect((await lookupNearby(INITIAL_NEARBY,data)).status).toBe("error");
  expect(loadNearbyAnchors).not.toHaveBeenCalled();
  const session={accountId:7,role:"rol_visitante"} as const;
  vi.mocked(getVerifiedSession).mockResolvedValue(session);
  vi.mocked(loadNearbyAnchors).mockResolvedValue([]);
  expect(await lookupNearby(INITIAL_NEARBY,data)).toEqual({status:"ok",message:"",anchors:[],revision:1});
  expect(loadNearbyAnchors).toHaveBeenCalledWith(session,{latitude:10.5,longitude:-66.9,elevation:900});
}
it("conserva todos los horarios al modificar un hito",fullSchedules);
it("no reemplaza horarios si el formulario está incompleto",missingSchedules);
it("consulta proximidad solo bajo sesión verificada",nearby);

async function auditDenied():Promise<void> {
  const log=vi.spyOn(console,"info").mockImplementation(function ignore():void {});
  try {
    vi.mocked(getVerifiedSession).mockResolvedValue(null);
    const data=territoryForm();data.set("contrasena","SECRET-AUDIT-FORM");
    await saveTerritory(INITIAL_FORM_STATE,data);
    const output=log.mock.calls.map(function line(call){return String(call[0]);}).join("\n");
    expect(output).not.toContain("SECRET-AUDIT-FORM");
    expect(output).not.toContain("999");
    expect(JSON.parse(String(log.mock.calls[0][0]))).toMatchObject({stage:"action",operation:"saveTerritory",accountId:null,outcome:"denied"});
  } finally {log.mockRestore();}
}
it("audita rechazo previo al gestor sin datos del formulario",auditDenied);
