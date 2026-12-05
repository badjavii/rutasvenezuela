/**
 * @file catalog-sample.ts
 * @author Javier Otero
 * @brief Datos ficticios y campos de V14/V15 para revisar el diseño.
 * @note No representan registros persistidos ni sustituyen las rutinas SQL.
 */
import type { CatalogField } from "@/components/views/heritage/catalog-form";
import type { PickerOption } from "@/components/forms/multi-picker";
import { encodeKeyParts } from "@/lib/key-parts";

export type CatalogTab = "hitos" | "categorias" | "eventos" | "anclajes" | "recursos";
export interface CatalogRow {
  key: string;
  name: string;
  detail: string;
  status: string;
  values: Record<string,string>;
  blocked: string;
}
export interface CatalogConfig {
  tab: CatalogTab;
  label: string;
  singular: string;
  fields: CatalogField[];
  rows: CatalogRow[];
}

function options(values: string[]): PickerOption[] {
  function make(value: string): PickerOption { return {value:value,label:value,detail:""}; }
  return values.map(make);
}

const LANDMARK = encodeKeyParts(["Miranda","Chacao","Chacao","Galería de demostración"]);
const LANDMARK_2 = encodeKeyParts(["Distrito Capital","Libertador","Catedral","Centro histórico de demostración"]);
export const LANDMARK_OPTIONS: PickerOption[] = [
  {value:LANDMARK,label:"Galería de demostración",detail:"Miranda · Chacao"},
  {value:LANDMARK_2,label:"Centro histórico de demostración",detail:"Distrito Capital · Libertador"}
];
export const SEGMENT_OPTIONS: PickerOption[] = [
  {value:encodeKeyParts(["Miranda","Chacao","Vía de muestra","1"]),label:"Vía de muestra · Tramo 1",detail:"Miranda · Chacao"},
  {value:encodeKeyParts(["Miranda","Chacao","Vía de muestra","2"]),label:"Vía de muestra · Tramo 2",detail:"Miranda · Chacao"}
];
const PARISH_OPTIONS: PickerOption[] = [
  {value:encodeKeyParts(["Miranda","Chacao","Chacao"]),label:"Chacao",detail:"Miranda · Chacao"},
  {value:encodeKeyParts(["Distrito Capital","Libertador","Catedral"]),label:"Catedral",detail:"Distrito Capital · Libertador"}
];
const CATEGORIES = options(["Arte y cultura","Museo","Patrimonio histórico"]);
const STATUSES = options(["disponible","en restauración","clausurado temporalmente","cerrado permanentemente"]);
const RESOURCE_OPTIONS: PickerOption[] = [{value:"7",label:"7 · Modelo de muestra",detail:"glb · v1"},{value:"8",label:"8 · Recurso libre",detail:"gltf · v1"}];
const ACCESS = options(["Sí","No"]);
const DAYS = options(["lunes","martes","miércoles","jueves","viernes","sábado","domingo"]);
const HITOS: CatalogConfig = {
  tab:"hitos",label:"Hitos",singular:"hito",
  fields:[
    {name:"nombre",label:"Nombre",kind:"text",required:true},
    {name:"territorio",label:"Estado / Municipio / Parroquia",kind:"select",required:true,options:PARISH_OPTIONS},
    {name:"descripcion",label:"Descripción",kind:"textarea",required:true},
    {name:"categorias",label:"Categorías",kind:"multiple",required:true,options:CATEGORIES},
    {name:"estado",label:"Estado operativo",kind:"select",required:true,options:STATUSES},
    {name:"libre",label:"Libre acceso",kind:"select",required:true,options:ACCESS},
    {name:"dia",label:"Día de apertura (un intervalo de ejemplo)",kind:"select",options:DAYS},
    {name:"apertura",label:"Hora de apertura",kind:"time"},
    {name:"cierre",label:"Hora de cierre",kind:"time"},
    {name:"latitud",label:"Latitud",kind:"number",required:true},
    {name:"longitud",label:"Longitud",kind:"number",required:true},
    {name:"elevacion",label:"Elevación (m)",kind:"number",required:true},
    {name:"altura",label:"Altura dentro de la estructura (m)",kind:"number"},
    {name:"tramo",label:"Tramo opcional",kind:"select",options:SEGMENT_OPTIONS}
  ],
  rows:[
    {key:LANDMARK,name:"Galería de demostración",detail:"Miranda · Chacao · Arte y cultura",status:"disponible",blocked:"Tiene un evento cultural asociado.",values:{nombre:"Galería de demostración",territorio:PARISH_OPTIONS[0].value,descripcion:"Hito ficticio.",categorias:"Arte y cultura",estado:"disponible",libre:"No",dia:"lunes",apertura:"09:00",cierre:"17:00",latitud:"10.4954",longitud:"-66.853",elevacion:"870",altura:"",tramo:""}},
    {key:LANDMARK_2,name:"Centro histórico de demostración",detail:"Distrito Capital · Libertador · Patrimonio histórico",status:"en restauración",blocked:"",values:{nombre:"Centro histórico de demostración",territorio:PARISH_OPTIONS[1].value,descripcion:"Hito ficticio.",categorias:"Patrimonio histórico",estado:"en restauración",libre:"Sí",latitud:"10.5061",longitud:"-66.9145",elevacion:"900",altura:"",tramo:""}}
  ]
};
const CATEGORIAS: CatalogConfig = {
  tab:"categorias",label:"Categorías",singular:"categoría",fields:[{name:"nombre",label:"Denominación",kind:"text",required:true}],
  rows:[{key:"Arte y cultura",name:"Arte y cultura",detail:"Categoría de un hito",status:"En uso",blocked:"Es la única categoría de un hito (RR-13).",values:{nombre:"Arte y cultura"}},{key:"Museo",name:"Museo",detail:"Sin hitos en la muestra",status:"Sin uso",blocked:"",values:{nombre:"Museo"}}]
};
const EVENTOS: CatalogConfig = {
  tab:"eventos",label:"Eventos",singular:"evento",fields:[{name:"hito",label:"Hito",kind:"select",options:LANDMARK_OPTIONS,required:true},{name:"nombre",label:"Nombre del evento",kind:"text",required:true},{name:"fecha",label:"Fecha de inicio",kind:"date",required:true}],
  rows:[{key:encodeKeyParts([LANDMARK,"Jornada cultural","2026-12-08"]),name:"Jornada cultural",detail:"Galería de demostración · 8 dic 2026",status:"Programado",blocked:"",values:{hito:LANDMARK,nombre:"Jornada cultural",fecha:"2026-12-08"}}]
};
const ANCLAJES: CatalogConfig = {
  tab:"anclajes",label:"Anclajes",singular:"anclaje",
  fields:[
    {name:"hito",label:"Hito",kind:"select",options:LANDMARK_OPTIONS,required:true},
    {name:"latitud",label:"Latitud",kind:"number",required:true},{name:"longitud",label:"Longitud",kind:"number",required:true},
    {name:"altitud",label:"Altitud respecto al suelo (m)",kind:"number",required:true,help:"No equivale a la elevación del hito."},
    {name:"azimut",label:"Azimut (°)",kind:"number",required:true},{name:"inclinacion",label:"Inclinación (°)",kind:"number",required:true},{name:"rotacion",label:"Rotación (°)",kind:"number",required:true},
    {name:"radio",label:"Radio de activación (m)",kind:"number",required:true},{name:"escala",label:"Escala",kind:"number",required:true},
    {name:"recurso",label:"Recurso 3D",kind:"select",options:RESOURCE_OPTIONS,required:true},{name:"enlaces",label:"Hipervínculos (uno por línea)",kind:"textarea"}
  ],
  rows:[{key:encodeKeyParts([LANDMARK,"10.4954","-66.853","2"]),name:"Anclaje de la galería",detail:"Altitud 2 m · Radio 15 m",status:"Recurso 7",blocked:"",values:{hito:LANDMARK,latitud:"10.4954",longitud:"-66.853",altitud:"2",azimut:"0",inclinacion:"0",rotacion:"0",radio:"15",escala:"1",recurso:"7",enlaces:"https://example.org"}}]
};
const RECURSOS: CatalogConfig = {
  tab:"recursos",label:"Recursos 3D",singular:"recurso",
  fields:[{name:"id",label:"Identificador",kind:"number",required:true},{name:"formato",label:"Formato",kind:"text",required:true},{name:"version",label:"Versión",kind:"text",required:true},{name:"tamano",label:"Tamaño (MB)",kind:"number",required:true},{name:"ruta",label:"Ruta de almacenamiento",kind:"text",required:true},{name:"descripcion",label:"Descripción",kind:"textarea",required:true}],
  rows:[{key:"7",name:"Modelo de muestra",detail:"glb · v1 · 2 MB",status:"1 anclaje",blocked:"El recurso está asociado a un punto geoespacial.",values:{id:"7",formato:"glb",version:"1",tamano:"2",ruta:"demo/model.glb",descripcion:"Modelo de muestra"}},{key:"8",name:"Recurso libre",detail:"gltf · v1 · 1 MB",status:"Sin uso",blocked:"",values:{id:"8",formato:"gltf",version:"1",tamano:"1",ruta:"demo/other.gltf",descripcion:"Recurso libre"}}]
};
const CONFIGS = [HITOS,CATEGORIAS,EVENTOS,ANCLAJES,RECURSOS];

/** @brief Resuelve una pestaña conocida; rechaza rutas arbitrarias. */
export function catalogConfig(tab: string): CatalogConfig | null {
  for (const config of CONFIGS) {
    if (config.tab === tab) return config;
  }
  return null;
}

/** @brief Genera claves de muestra respetando el ámbito de cada relación. */
export function catalogKey(tab: CatalogTab, values: Record<string,string>): string {
  switch (tab) {
    case "hitos": {
      const territory: unknown = JSON.parse(values.territorio || "[]");
      if (Array.isArray(territory)) return encodeKeyParts([...territory,values.nombre]);
      return "";
    }
    case "categorias": return values.nombre;
    case "eventos": return encodeKeyParts([values.hito,values.nombre,values.fecha]);
    case "anclajes": return encodeKeyParts([values.hito,String(Number(values.latitud)),String(Number(values.longitud)),String(Number(values.altitud))]);
    case "recursos": return String(Number(values.id));
  }
}
