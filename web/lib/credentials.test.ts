import { describe, expect, it } from "vitest";
import { readReservation } from "./credentials";

function reservationForm() {
  const form = new FormData();
  form.set("destination", JSON.stringify(["Museo", "Centro", "P", "Hito"]));
  form.set("scheduled", "2026-12-12T10:00");
  form.set("people", "2");
  form.set("amount", "15.50");
  form.set("validator", "7");
  return form;
}

describe("datos de la reserva de V08", function () {
  it("conserva la hora local y la clave completa de la promoción", function () {
    const form = reservationForm();
    form.set("promotion", JSON.stringify(["Paseo", "2026-12-01"]));
    expect(readReservation(form)).toEqual({
      destination: ["Museo", "Centro", "P", "Hito"],
      scheduled: "2026-12-12T10:00",
      people: 2, amount: "15.50", validator: 7,
      promotion: ["Paseo", "2026-12-01"],
    });
  });

  it("acepta la reserva de un comercio sin promoción", function () {
    const form = reservationForm();
    form.set("destination", JSON.stringify(["J-EXP"]));
    expect(readReservation(form)).toMatchObject({ destination: ["J-EXP"], promotion: null });
  });

  it("rechaza un formulario con destino incompleto", function () {
    const form = reservationForm();
    form.set("destination", JSON.stringify(["Museo", "Centro"]));
    expect(readReservation(form)).toBeNull();
  });
});
