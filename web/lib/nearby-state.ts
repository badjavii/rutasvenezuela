/**
 * @file nearby-state.ts
 * @author Javier Otero
 * @brief Estado serializable de búsqueda geográfica de V05.
 */
import type {ArAnchor} from "./ar-anchor";
export interface NearbyState {status:"idle"|"error"|"ok";message:string;anchors:ArAnchor[];revision:number}
export const INITIAL_NEARBY:NearbyState={status:"idle",message:"",anchors:[],revision:0};
