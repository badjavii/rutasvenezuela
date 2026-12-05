/**
 * @file catalog-read.ts
 * @author Javier Otero
 * @brief Adaptadores de datos reales para V14/V15.
 * @note No utiliza fixtures, permisos ni reglas de presentación de /muestra.
 */
import "server-only";
import type {Session} from "./db/session";
import type {HitoKey} from "./repositories/events";
import {listEvents} from "./repositories/events";
import {listCategories,listLandmarks,getLandmark} from "./repositories/heritage";
import {listResources,listAnchors} from "./repositories/spatial";
import {listMunicipalitySegments} from "./repositories/mobility-reference";
import {loadTerritoryLevel,loadMunicipalityOptions} from "./territory-catalog";
import {objectField,stringField,finiteField,booleanField,arrayField,keyFields} from "@/lib/routine-fields";
import {encodeKeyParts,decodeKeyParts} from "@/lib/key-parts";
import type {PickerOption} from "@/components/forms/multi-picker";
import type {CatalogField} from "@/components/views/heritage/catalog-form";

export interface LiveCatalogRow {key:string;name:string;detail:string;status:string;values:Record<string,string>}
export interface LiveCatalog {label:string;singular:string;rows:LiveCatalogRow[];fields:CatalogField[]}
const HITO=["nombre_estado","nombre_municipio","nombre_parroquia","nombre_hito"];
function option(name:string):PickerOption{return {value:name,label:name,detail:""};}
function landmarkKey(row:Record<string,unknown>):HitoKey {
  const key=keyFields(row,HITO);
  return {state:key[0],municipality:key[1],parish:key[2],name:key[3]};
}
function keyParts(key:HitoKey):string[]{return [key.state,key.municipality,key.parish,key.name];}
function hitoOption(key:HitoKey):PickerOption{return {value:encodeKeyParts(keyParts(key)),label:key.name,detail:keyParts(key).slice(0,3).join(" · ")};}
function value(row:Record<string,unknown>,name:string):string {return String(finiteField(row[name]));}

async function loadLandmarkFields(session:Session):Promise<CatalogField[]> {
  const parish:PickerOption[]=[];
  const segments:PickerOption[]=[];
  for(const municipality of await loadMunicipalityOptions(session)) {
    const key=decodeKeyParts(municipality.value,[100,100]);
    if(key===null)throw new Error("Municipio inválido.");
    for(const item of await loadTerritoryLevel(session,key)) parish.push({value:encodeKeyParts(item),label:item[2],detail:item.slice(0,2).join(" · ")});
    for(const item of await listMunicipalitySegments(session,key[0],key[1])) segments.push({value:encodeKeyParts([item.state,item.municipality,item.road,String(item.number)]),label:item.road+" · "+item.number,detail:item.state+" · "+item.municipality});
  }
  return [
    {name:"nombre",label:"Nombre",kind:"text",required:true},
    {name:"territorio",label:"Estado / Municipio / Parroquia",kind:"select",required:true,options:parish},
    {name:"descripcion",label:"Descripción",kind:"textarea",required:true},
    {name:"categorias",label:"Categorías",kind:"multiple",required:true,options:(await listCategories(session)).map(option)},
    {name:"estado",label:"Estado operativo",kind:"select",required:true,options:["disponible","en restauración","clausurado temporalmente","cerrado permanentemente"].map(option)},
    {name:"libre",label:"Libre acceso",kind:"select",required:true,options:["Sí","No"].map(option)},
    {name:"horarios",label:"Horarios de visita",kind:"textarea",help:"Un intervalo por línea: lunes | 09:00 | 17:00. Conserva todos los intervalos; vacío para libre acceso."},
    {name:"latitud",label:"Latitud",kind:"number",required:true},{name:"longitud",label:"Longitud",kind:"number",required:true},
    {name:"elevacion",label:"Elevación (m)",kind:"number",required:true},{name:"altura",label:"Altura dentro de la estructura (m)",kind:"number"},
    {name:"tramo",label:"Tramo opcional",kind:"select",options:segments}
  ];
}
async function landmarkRow(session:Session,key:HitoKey):Promise<LiveCatalogRow> {
  const row=await getLandmark(session,key);
  const location=objectField(row.ubicacion);
  const categories=arrayField(row.categorias).map(stringField);
  const hours:string[]=[];
  for(const item of arrayField(row.horarios)) {
    const schedule=objectField(item);
    hours.push([stringField(schedule.dia_semana),stringField(schedule.hora_apertura),stringField(schedule.hora_cierre)].join(" | "));
  }
  let free="No";
  if(booleanField(row.libre_acceso))free="Sí";
  let height="";
  if(row.altura_dentro_estructura!==null)height=value(row,"altura_dentro_estructura");
  let segment="";
  if(row.tramo!==null) {
    const item=objectField(row.tramo);
    segment=encodeKeyParts([...keyFields(item,["estado_tramo","municipio_tramo","nombre_via"]),value(item,"numero_tramo")]);
  }
  const status=stringField(row.estado_operativo);
  return {key:encodeKeyParts(keyParts(key)),name:key.name,detail:keyParts(key).slice(0,3).join(" · "),status:status,
    values:{nombre:key.name,territorio:encodeKeyParts(keyParts(key).slice(0,3)),descripcion:stringField(row.descripcion),
      categorias:JSON.stringify(categories),estado:status,libre:free,horarios:hours.join("\n"),latitud:value(location,"latitud"),longitud:value(location,"longitud"),
      elevacion:value(location,"elevacion"),altura:height,tramo:segment}};
}
function resourceFields():CatalogField[] {
  return [{name:"id",label:"Identificador",kind:"number",required:true},{name:"formato",label:"Formato",kind:"text",required:true},
    {name:"version",label:"Versión",kind:"text",required:true},{name:"tamano",label:"Tamaño (MB)",kind:"number",required:true},
    {name:"ruta",label:"Ruta de almacenamiento",kind:"text",required:true},{name:"descripcion",label:"Descripción",kind:"textarea",required:true}];
}
function resourceRow(row:Record<string,unknown>):LiveCatalogRow {
  const id=value(row,"id_recurso"),name=stringField(row.descripcion),format=stringField(row.formato),version=stringField(row.version);
  return {key:id,name:name,detail:"ID "+id+" · "+format+" · "+value(row,"tamano_mb")+" MB",status:"Versión "+version,
    values:{id:id,formato:format,version:version,tamano:value(row,"tamano_mb"),ruta:stringField(row.ruta_almacenamiento),descripcion:name}};
}
function anchorFields(hitos:PickerOption[],resources:PickerOption[]):CatalogField[] {
  return [{name:"hito",label:"Hito",kind:"select",required:true,options:hitos},
    {name:"latitud",label:"Latitud",kind:"number",required:true},{name:"longitud",label:"Longitud",kind:"number",required:true},
    {name:"altitud",label:"Altitud respecto al suelo (m)",kind:"number",required:true},{name:"azimut",label:"Azimut (°)",kind:"number",required:true},
    {name:"inclinacion",label:"Inclinación (°)",kind:"number",required:true},{name:"rotacion",label:"Rotación (°)",kind:"number",required:true},
    {name:"radio",label:"Radio de activación (m)",kind:"number",required:true},{name:"escala",label:"Escala",kind:"number",required:true},
    {name:"recurso",label:"Recurso 3D",kind:"select",required:true,options:resources},{name:"enlaces",label:"Hipervínculos (uno por línea)",kind:"textarea"}];
}

/** @brief Carga una pestaña usando solo funciones autorizadas y claves del modelo. */
export async function loadCatalog(session:Session,tab:string):Promise<LiveCatalog|null> {
  const rows:LiveCatalogRow[]=[];
  if(tab==="categorias") {
    for(const name of await listCategories(session)) rows.push({key:name,name:name,detail:"Categoría patrimonial",status:"Catálogo",values:{nombre:name}});
    return {label:"Categorías",singular:"categoría",rows:rows,fields:[{name:"nombre",label:"Denominación",kind:"text",required:true}]};
  }
  if(tab==="recursos") {
    for(const item of await listResources(session)) rows.push(resourceRow(item));
    return {label:"Recursos 3D",singular:"recurso",rows:rows,fields:resourceFields()};
  }
  const hitos=(await listLandmarks(session)).map(landmarkKey);
  if(tab==="hitos") {
    for(const item of hitos)rows.push(await landmarkRow(session,item));
    return {label:"Hitos",singular:"hito",rows:rows,fields:await loadLandmarkFields(session)};
  }
  if(tab==="eventos") {
    for(const key of hitos) {
      const hito=encodeKeyParts(keyParts(key));
      for(const event of await listEvents(session,key)) rows.push({key:encodeKeyParts([hito,event.eventName,event.startDate]),name:event.eventName,detail:key.name+" · "+event.startDate,status:"Evento",values:{hito:hito,nombre:event.eventName,fecha:event.startDate}});
    }
    return {label:"Eventos",singular:"evento",rows:rows,fields:[{name:"hito",label:"Hito",kind:"select",required:true,options:hitos.map(hitoOption)},{name:"nombre",label:"Nombre del evento",kind:"text",required:true},{name:"fecha",label:"Fecha de inicio",kind:"date",required:true}]};
  }
  if(tab==="anclajes") {
    const resources:PickerOption[]=[];
    for(const row of await listResources(session))resources.push({value:value(row,"id_recurso"),label:stringField(row.descripcion),detail:stringField(row.formato)});
    for(const key of hitos) {
      const hito=encodeKeyParts(keyParts(key));
      for(const item of await listAnchors(session,key)) {
        const lat=value(item,"latitud"),lon=value(item,"longitud"),altitude=value(item,"altitud_respecto_suelo"),resource=value(item,"id_recurso");
        rows.push({key:encodeKeyParts([hito,lat,lon,altitude]),name:key.name,detail:"Altitud "+altitude+" m · Radio "+value(item,"radio_activacion")+" m",status:"Recurso "+resource,
          values:{hito:hito,latitud:lat,longitud:lon,altitud:altitude,azimut:value(item,"azimut"),inclinacion:value(item,"inclinacion"),rotacion:value(item,"rotacion"),
            radio:value(item,"radio_activacion"),escala:value(item,"escala_visualizacion"),recurso:resource,enlaces:arrayField(item.hipervinculos).map(stringField).join("\n")}});
      }
    }
    return {label:"Anclajes",singular:"anclaje",rows:rows,fields:anchorFields(hitos.map(hitoOption),resources)};
  }
  return null;
}
