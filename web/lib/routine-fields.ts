/**
 * @file routine-fields.ts
 * @author Javier Otero
 * @brief Lectura tipada de objetos JSON devueltos por las rutinas del gestor.
 */
export function objectField(value:unknown):Record<string,unknown> {
  if(typeof value!=="object" || value===null || Array.isArray(value)) throw new Error("Respuesta del gestor inválida.");
  return value as Record<string,unknown>;
}
export function stringField(value:unknown):string {
  if(typeof value!=="string") throw new Error("Texto del gestor inválido.");
  return value;
}
export function finiteField(value:unknown):number {
  // pg devuelve NUMERIC de columnas relacionales como texto; JSONB como número.
  let number:number;
  if(typeof value==="number") number=value;
  else if(typeof value==="string" && /^-?[0-9]+(?:\.[0-9]+)?$/.test(value)) number=Number(value);
  else throw new Error("Número del gestor inválido.");
  if(!Number.isFinite(number)) throw new Error("Número del gestor inválido.");
  return number;
}
export function booleanField(value:unknown):boolean {
  if(typeof value!=="boolean") throw new Error("Booleano del gestor inválido.");
  return value;
}
export function arrayField(value:unknown):unknown[] {
  if(!Array.isArray(value)) throw new Error("Colección del gestor inválida.");
  return value;
}
export function keyFields(row:Record<string,unknown>,names:string[]):string[] {
  const result:string[]=[];
  for(const name of names) result.push(stringField(row[name]));
  return result;
}
