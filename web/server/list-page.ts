/**
 * @file list-page.ts
 * @author Javier Otero
 * @brief Paginación temporal de resultados ya autorizados por el gestor.
 * @note No consulta tablas ni calcula permisos. Migrar a paginación SQL
 * cuando las funciones de listado tengan sus parámetros correspondientes.
 */
import "server-only";
import type { ListParams } from "./lists";

export function listPage<Row>(rows:Row[],params:ListParams,text:(row:Row)=>string,sortValue:(row:Row,column:string)=>string|number):{rows:Row[];total:number} {
  const needle=params.query.toLowerCase();
  function matches(row:Row):boolean {return text(row).toLowerCase().includes(needle);}
  function compare(a:Row,b:Row):number {return String(sortValue(a,params.sort)).localeCompare(String(sortValue(b,params.sort)),"es",{numeric:true});}
  const filtered=rows.filter(matches).sort(compare);
  if(params.direction==="desc") filtered.reverse();
  return {rows:filtered.slice(params.offset,params.offset+params.limit),total:filtered.length};
}
