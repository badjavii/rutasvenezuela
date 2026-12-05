export interface RouteReview {
  codigo_resena: string;
  autor: string;
  calificacion: number;
  indice_seguridad: number;
  fecha_emision: string;
  opinion_textual: string;
  recorrido_verificado: boolean;
}

export const reviewLabels = {
  fecha_emision: "Fecha",
  autor: "Visitante",
  calificacion: "Calificación",
  indice_seguridad: "Seguridad percibida",
  opinion_textual: "Opinión",
  recorrido_verificado: "Recorrido verificado",
};
