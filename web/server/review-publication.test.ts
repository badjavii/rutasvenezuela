/**
 * @file review-publication.test.ts
 * @author Javier Otero
 * @brief Verifica el servicio de aplicación sin autenticar ni conectarse al gestor.
 */
import {beforeEach,expect,it,vi} from "vitest";
import type {Session} from "./db/session";
import {publishReview} from "./review-publication";
import {publishRouteReview,publishLandmarkReview} from "./repositories/evaluations";
vi.mock("./repositories/evaluations");
const SESSION:Session={accountId:42,role:"rol_visitante"};
function form(kind:string):FormData {
  const data=new FormData();
  data.set("trip","17");data.set("kind",kind);
  const key=["Miranda","Sucre"];
  if(kind==="hito") key.push("P","H");
  else key.push("R");
  data.set("target",JSON.stringify(key));data.set("experience","5");data.set("safety","4");data.set("opinion","Visita");
  return data;
}
function reset():void {vi.resetAllMocks();}
beforeEach(reset);
async function route():Promise<void> {
  vi.mocked(publishRouteReview).mockResolvedValue("TEST-REVIEW");
  const result=await publishReview(SESSION,form("ruta"));
  expect(publishRouteReview).toHaveBeenCalledWith(SESSION,17,{state:"Miranda",municipality:"Sucre",name:"R"},{experience:5,safety:4,opinion:"Visita"});
  expect(result.status).toBe("ok");expect(result.message).toContain("TEST-REVIEW");
}
async function landmark():Promise<void> {
  vi.mocked(publishLandmarkReview).mockResolvedValue("TEST-HITO");
  expect((await publishReview(SESSION,form("hito"))).status).toBe("ok");
  expect(publishLandmarkReview).toHaveBeenCalledWith(SESSION,17,{state:"Miranda",municipality:"Sucre",parish:"P",name:"H"},{experience:5,safety:4,opinion:"Visita"});
}
async function rejected():Promise<void> {
  vi.mocked(publishRouteReview).mockRejectedValue({code:"42501",message:"Detalle privado"});
  const result=await publishReview(SESSION,form("ruta"));
  expect(result.status).toBe("error");expect(result.message).not.toContain("Detalle privado");expect(result.values?.opinion).toBe("Visita");
}
async function format():Promise<void> {
  const data=form("ruta");data.set("safety","7");
  const result=await publishReview(SESSION,data);
  expect(result.status).toBe("error");expect(publishRouteReview).not.toHaveBeenCalled();
}
it("publica ruta y conserva el código del gestor",route);
it("publica hito con clave compuesta",landmark);
it("maneja rechazo sin filtrar datos internos",rejected);
it("rechaza formato antes de invocar el repositorio",format);
