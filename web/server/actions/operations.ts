"use server";
/**
 * @file operations.ts
 * @author Javier Otero
 * @brief Server Actions de territorio, instituciones, patrimonio e incidencias.
 * @security No recibe sesión ni rol del cliente. Usa repositorios y parámetros
 * enlazados; las validaciones de negocio permanecen en PostgreSQL.
 */
import type { FormState } from "@/lib/form-state";
import type { Session } from "../db/session";
import { field,parts,numeric,fields,dateField,protectedAction,fieldInputError } from "./action-context";
import * as territory from "../repositories/territory";
import * as institutions from "../repositories/institutions";
import * as heritage from "../repositories/heritage";
import * as events from "../repositories/events";
import * as spatial from "../repositories/spatial";
import * as incidents from "../repositories/incidents";
import type { HitoKey } from "../repositories/events";
import type { SegmentKey,LandmarkDraft,LandmarkSchedule } from "../repositories/heritage";
import type { AnchorDraft,PointKey,ResourceDraft } from "../repositories/spatial";

const ADMIN=["rol_administrador"] as const;
const OFFICER=["rol_funcionario"] as const;
const REPORTERS=["rol_visitante","rol_guia","rol_funcionario"] as const;
const TERRITORY_PATH=["/admin/territorio"];
const INSTITUTION_PATH=["/admin/actores/instituciones"];
const CATALOG_PATH=["/admin/hitos","/admin/realidad-aumentada"];
const INCIDENT_PATH=["/incidencias","/reportes/conservacion-e-incidencias"];
const INSTITUTION_FIELDS=["rif","denominacion","nivel","enlace","decreto"];
const CATALOG_FIELDS=["tab","previous","nombre","territorio","descripcion","estado","libre","horarios","latitud","longitud","elevacion","altura","tramo","hito","fecha","altitud","azimut","inclinacion","rotacion","radio","escala","recurso","enlaces","id","formato","version","tamano","ruta"];
const SAVED="Registro guardado.";
const DELETED="Registro eliminado.";

function depthOf(data:FormData):number {
  const depth=numeric(field(data,"depth",1),"depth",true);
  if (depth>3) throw fieldInputError("depth","Nivel territorial inválido.");
  return depth;
}
function territoryParts(value:string,depth:number,name:string):string[] {
  return parts(value,Array<number>(depth).fill(100),name);
}

/** @brief Alta o modificación de estado, municipio o parroquia por clave compuesta. */
export async function saveTerritory(_previous:FormState,data:FormData):Promise<FormState> {
  async function operation(session:Session):Promise<string> {
    const depth=depthOf(data);
    const name=field(data,"nombre",100).trim();
    let parent:string[]=[];
    if (depth>1) parent=territoryParts(field(data,"parent"),depth-1,"parent");
    const previous=field(data,"previous",1000,false);
    let old:string[]|null=null;
    if (previous!=="") old=territoryParts(previous,depth,"previous");
    if (depth===1) {
      if (old===null) await territory.createState(session,name);
      else await territory.updateState(session,old[0],name);
    } else if (depth===2) {
      if (old===null) await territory.createMunicipality(session,parent[0],name);
      else await territory.updateMunicipality(session,old[0],old[1],parent[0],name);
    } else {
      if (old===null) await territory.createParish(session,parent[0],parent[1],name);
      else await territory.updateParish(session,old[0],old[1],old[2],parent[0],parent[1],name);
    }
    return SAVED;
  }
  return protectedAction(ADMIN,data,["nombre","parent"],[],TERRITORY_PATH,operation,"saveTerritory");
}

/** @brief Elimina una división; el gestor verifica todas sus referencias. */
export async function deleteTerritory(_previous:FormState,data:FormData):Promise<FormState> {
  async function operation(session:Session):Promise<string> {
    const depth=depthOf(data);
    const key=territoryParts(field(data,"key"),depth,"key");
    if (depth===1) await territory.deleteState(session,key[0]);
    else if (depth===2) await territory.deleteMunicipality(session,key[0],key[1]);
    else await territory.deleteParish(session,key[0],key[1],key[2]);
    return DELETED;
  }
  return protectedAction(ADMIN,data,[],[],TERRITORY_PATH,operation,"deleteTerritory");
}

/** @brief Registra o modifica institución, cuenta y competencias en una sola rutina. */
export async function saveInstitution(_previous:FormState,data:FormData):Promise<FormState> {
  async function operation(session:Session):Promise<string> {
    const municipalities:institutions.MunicipalityKey[]=[];
    for (const value of fields(data,"municipio")) {
      const key=parts(value,[100,100],"municipio");
      municipalities.push({state:key[0],municipality:key[1]});
    }
    const draft={rif:field(data,"rif",30),name:field(data,"denominacion",100),level:field(data,"nivel",30),
      liaison:field(data,"enlace",100),decree:field(data,"decreto",100),municipalities:municipalities};
    const previous=field(data,"previous",30,false);
    const password=field(data,"contrasena",72,false);
    if (previous==="") {
      if (password==="") throw fieldInputError("contrasena","Introduce una contraseña.");
      await institutions.createInstitution(session,draft,password);
    } else {
      let next:string|null=password;
      if (password==="") next=null;
      await institutions.updateInstitution(session,previous,draft,next);
    }
    return SAVED;
  }
  // La contraseña nunca se devuelve en FormState.
  return protectedAction(ADMIN,data,INSTITUTION_FIELDS,["municipio"],INSTITUTION_PATH,operation,"saveInstitution");
}

/** @brief Elimina una institución mediante su RIF. */
export async function deleteInstitution(_previous:FormState,data:FormData):Promise<FormState> {
  async function operation(session:Session):Promise<string> {
    await institutions.deleteInstitution(session,field(data,"rif",30));return DELETED;
  }
  return protectedAction(ADMIN,data,[],[],INSTITUTION_PATH,operation,"deleteInstitution");
}

function hito(value:string,name:string):HitoKey {
  const key=parts(value,[100,100,100,100],name);
  return {state:key[0],municipality:key[1],parish:key[2],name:key[3]};
}
function segment(value:string,name:string):SegmentKey {
  const key=parts(value,[100,100,100,10],name);
  return {state:key[0],municipality:key[1],road:key[2],number:numeric(key[3],name,true)};
}
function numberField(data:FormData,name:string,integer=false):number {
  return numeric(field(data,name,50),name,integer);
}
function trimSchedulePart(value:string):string {return value.trim();}
function landmarkDraft(data:FormData):LandmarkDraft {
  const key=parts(field(data,"territorio"),[100,100,100],"territorio");
  const access=field(data,"libre",3);
  if (access!=="Sí" && access!=="No") throw fieldInputError("libre","Selecciona el tipo de acceso.");
  const schedules:LandmarkSchedule[]=[];
  // Recibir el conjunto completo, incluso vacío; no perder horarios al editar.
  const rawSchedules=data.get("horarios");
  if(typeof rawSchedules!=="string" || rawSchedules.length>10000) throw fieldInputError("horarios","Envía todos los horarios del hito.");
  for(const line of rawSchedules.split("\n")) {
    if(line.trim()==="") continue;
    const pieces=line.split("|").map(trimSchedulePart);
    if(pieces.length!==3 || !/^[\p{L}]+$/u.test(pieces[0]) || !/^\d{2}:\d{2}(?::\d{2})?$/.test(pieces[1]) || !/^\d{2}:\d{2}(?::\d{2})?$/.test(pieces[2])) {
      throw fieldInputError("horarios","Usa día | HH:MM | HH:MM, un intervalo por línea.");
    }
    schedules.push({day:pieces[0],opens:pieces[1],closes:pieces[2]});
  }
  const height=field(data,"altura",50,false);
  let parsedHeight:number|null=null;
  if (height!=="") parsedHeight=numeric(height,"altura");
  const section=field(data,"tramo",1000,false);
  let linkedSegment:SegmentKey|null=null;
  if (section!=="") linkedSegment=segment(section,"tramo");
  return {key:{state:key[0],municipality:key[1],parish:key[2],name:field(data,"nombre",100)},description:field(data,"descripcion"),
    freeAccess:access==="Sí",status:field(data,"estado",40),height:parsedHeight,latitude:numberField(data,"latitud"),longitude:numberField(data,"longitud"),
    elevation:numberField(data,"elevacion"),categories:fields(data,"categorias"),schedules:schedules,segment:linkedSegment};
}
function resourceDraft(data:FormData):ResourceDraft {
  return {id:numberField(data,"id",true),format:field(data,"formato",100),version:field(data,"version",100),sizeMb:numberField(data,"tamano"),storagePath:field(data,"ruta",2000),description:field(data,"descripcion")};
}
function anchorDraft(data:FormData):AnchorDraft {
  const links:string[]=[];
  for (const raw of field(data,"enlaces",10000,false).split("\n")) {
    if (raw.trim()!=="") links.push(raw.trim());
  }
  return {point:{latitude:numberField(data,"latitud"),longitude:numberField(data,"longitud"),altitude:numberField(data,"altitud"),
    azimuth:numberField(data,"azimut"),inclination:numberField(data,"inclinacion"),rotation:numberField(data,"rotacion"),activationRadius:numberField(data,"radio"),scale:numberField(data,"escala")},resourceId:numberField(data,"recurso",true),links:links};
}
function anchorKey(value:string):{key:HitoKey;point:PointKey} {
  const key=parts(value,[1000,50,50,50],"previous");
  return {key:hito(key[0],"previous"),point:{latitude:numeric(key[1],"previous"),longitude:numeric(key[2],"previous"),altitude:numeric(key[3],"previous")}};
}

/** @brief Invoca las operaciones de V14/V15 según una lista cerrada de catálogos. */
export async function saveCatalog(_previous:FormState,data:FormData):Promise<FormState> {
  async function operation(session:Session):Promise<string> {
    const tab=field(data,"tab",30);
    const previous=field(data,"previous",2000,false);
    if (tab==="categorias") {
      const name=field(data,"nombre",100);
      if (previous==="") await heritage.createCategory(session,name);
      else await heritage.updateCategory(session,previous,name);
    } else if (tab==="hitos") {
      const draft=landmarkDraft(data);
      if (previous==="") await heritage.createLandmark(session,draft);
      else await heritage.updateLandmark(session,hito(previous,"previous"),draft);
    } else if (tab==="eventos") {
      const key=hito(field(data,"hito"),"hito");
      const name=field(data,"nombre",100);
      const date=dateField(data,"fecha");
      if (previous==="") await events.createEvent(session,key,name,date);
      else {
        const old=parts(previous,[1000,100,10],"previous");
        // El procedimiento modifica nombre/fecha, no traslada el hito.
        if (JSON.stringify(hito(old[0],"previous"))!==JSON.stringify(key)) throw fieldInputError("hito","El evento conserva su hito original.");
        await events.updateEvent(session,key,old[1],old[2],name,date);
      }
    } else if (tab==="recursos") {
      const draft=resourceDraft(data);
      if (previous==="") await spatial.createResource(session,draft);
      else await spatial.updateResource(session,numeric(previous,"previous",true),draft);
    } else if (tab==="anclajes") {
      const key=hito(field(data,"hito"),"hito");
      const draft=anchorDraft(data);
      if (previous==="") await spatial.createAnchor(session,key,draft);
      else {
        const old=anchorKey(previous);
        if (JSON.stringify(old.key)!==JSON.stringify(key)) throw fieldInputError("hito","El anclaje conserva su hito original.");
        await spatial.updateAnchor(session,key,old.point,draft);
      }
    } else throw fieldInputError("tab","Catálogo inválido.");
    return SAVED;
  }
  return protectedAction(ADMIN,data,CATALOG_FIELDS,["categorias"],CATALOG_PATH,operation,"saveCatalog");
}

/** @brief Elimina por clave original; no elimina asociaciones manualmente en TypeScript. */
export async function deleteCatalog(_previous:FormState,data:FormData):Promise<FormState> {
  async function operation(session:Session):Promise<string> {
    const tab=field(data,"tab",30);
    const key=field(data,"key",2000);
    if (tab==="categorias") await heritage.deleteCategory(session,key);
    else if (tab==="hitos") await heritage.deleteLandmark(session,hito(key,"key"));
    else if (tab==="eventos") {
      const old=parts(key,[1000,100,10],"key");
      await events.deleteEvent(session,hito(old[0],"key"),old[1],old[2]);
    } else if (tab==="recursos") await spatial.deleteResource(session,numeric(key,"key",true));
    else if (tab==="anclajes") {
      const old=anchorKey(key);await spatial.deleteAnchor(session,old.key,old.point);
    } else throw fieldInputError("tab","Catálogo inválido.");
    return DELETED;
  }
  return protectedAction(ADMIN,data,[],[],CATALOG_PATH,operation,"deleteCatalog");
}

/** @brief HU-19: registra una incidencia con la identidad de la sesión verificada. */
export async function reportIncidentAction(_previous:FormState,data:FormData):Promise<FormState> {
  async function operation(session:Session):Promise<string> {
    const target=field(data,"landmark",1000,false);
    let landmark:HitoKey|null=null;
    if (target!=="") landmark=hito(target,"landmark");
    const segments:SegmentKey[]=[];
    for (const value of fields(data,"segments")) segments.push(segment(value,"segments"));
    const id=await incidents.reportIncident(session,{detectedAt:dateField(data,"detected",true),estimatedDate:dateField(data,"estimated"),
      severity:field(data,"severity",30),narrative:field(data,"narrative"),landmark:landmark,segments:segments});
    return "Reporte registrado. Número: "+id;
  }
  return protectedAction(REPORTERS,data,["landmark","detected","estimated","severity","narrative"],["segments"],INCIDENT_PATH,operation,"reportIncidentAction");
}

/** @brief HU-20/36/37: verifica, prorroga o cierra mediante el procedimiento correspondiente. */
export async function manageIncidentAction(_previous:FormState,data:FormData):Promise<FormState> {
  async function operation(session:Session):Promise<string> {
    const id=numberField(data,"id",true);
    const operation=field(data,"operation",30);
    if (operation==="verificar") {
      const decision=field(data,"decision",30);
      if (decision!=="confirmar" && decision!=="descartar") throw fieldInputError("decision","Decisión inválida.");
      let severity:string|null=null;
      if (decision==="confirmar") severity=field(data,"severity",30);
      await incidents.verifyIncident(session,id,decision==="confirmar",severity);
    } else if (operation==="prorrogar") await incidents.extendIncident(session,id,dateField(data,"date"),field(data,"reason"));
    else if (operation==="cerrar") await incidents.closeIncident(session,id);
    else throw fieldInputError("operation","Operación inválida.");
    return "Incidencia actualizada.";
  }
  return protectedAction(OFFICER,data,["date","reason","decision","severity"],[],INCIDENT_PATH,operation,"manageIncidentAction");
}
