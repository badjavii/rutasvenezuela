import Link from "next/link";
import type { Metadata } from "next";
import { Suspense } from "react";
import { DataTable } from "@/components/data-table/data-table";
import type { DataColumn, DataRow } from "@/components/data-table/data-table";
import { AppShell } from "@/components/layout/app-shell";
import { WeeklySchedule } from "@/components/schedule/weekly-schedule";
import { Badge } from "@/components/ui/badge";
import { buttonClass } from "@/components/ui/button";
import { Callout } from "@/components/ui/callout";
import { PageHeader } from "@/components/ui/page-header";
import { formatBolivars, formatDuration } from "@/lib/format";
import { parseListParams } from "@/server/lists";
import type { ListConfig, ListParams, RawSearchParams } from "@/server/lists";
import type { ActorRole } from "@/server/db/session";

// Muestra de la base de presentación, solo en desarrollo (npm run dev → /muestra; ver
// layout.tsx). Sirve para revisar los componentes compartidos sin base de datos: los
// datos son de ejemplo y viven en esta página.

export const metadata: Metadata = { title: "Muestra · RutasVenezuela" };

interface SampleStop {
  name: string;
  modality: string;
  equipment: number;
}

const SAMPLE_STOPS: SampleStop[] = [
  { name: "Plaza Venezuela", modality: "Metro", equipment: 4 },
  { name: "Bellas Artes", modality: "Metro", equipment: 3 },
  { name: "Parque Central", modality: "Autobús", equipment: 2 },
  { name: "Maripérez", modality: "Transporte por cable", equipment: 5 },
  { name: "La Guaira", modality: "Embarcadero", equipment: 3 },
  { name: "Capitolio", modality: "Metro", equipment: 6 },
  { name: "Los Caobos", modality: "Autobús", equipment: 1 },
];

const LIST_CONFIG: ListConfig = { sortable: ["name", "modality", "equipment"], defaultSort: "name", pageSize: 5 };

const COLUMNS: DataColumn[] = [
  { key: "name", label: "Parada", sortable: true },
  { key: "modality", label: "Modalidad", sortable: true },
  { key: "equipment", label: "Equipamiento", sortable: true, align: "right" },
];

const ROLES: ActorRole[] = ["rol_visitante", "rol_guia", "rol_comercio", "rol_ente", "rol_funcionario", "rol_administrador"];

function compareStops(sort: string): (left: SampleStop, right: SampleStop) => number {
  function byEquipment(left: SampleStop, right: SampleStop): number {
    return left.equipment - right.equipment;
  }
  function byModality(left: SampleStop, right: SampleStop): number {
    return left.modality.localeCompare(right.modality, "es");
  }
  function byName(left: SampleStop, right: SampleStop): number {
    return left.name.localeCompare(right.name, "es");
  }
  if (sort === "equipment") {
    return byEquipment;
  }
  if (sort === "modality") {
    return byModality;
  }
  return byName;
}

// En las vistas reales esto lo hace la rutina del gestor con LIMIT y OFFSET.
function samplePage(params: ListParams): { rows: DataRow[]; total: number } {
  const needle = params.query.toLowerCase();
  function matches(stop: SampleStop): boolean {
    return stop.name.toLowerCase().includes(needle);
  }
  const filtered = SAMPLE_STOPS.filter(matches).sort(compareStops(params.sort));
  if (params.direction === "desc") {
    filtered.reverse();
  }
  function toRow(stop: SampleStop): DataRow {
    return {
      id: stop.name,
      cells: {
        name: <span className="font-medium">{stop.name}</span>,
        modality: <Badge tone="neutral">{stop.modality}</Badge>,
        equipment: <span className="num">{stop.equipment} de 6</span>,
      },
    };
  }
  return { rows: filtered.slice(params.offset, params.offset + params.limit).map(toRow), total: filtered.length };
}

function toRole(value: string | string[] | undefined): ActorRole {
  for (const role of ROLES) {
    if (role === value) {
      return role;
    }
  }
  return "rol_administrador";
}

async function Showcase({ searchParams }: { searchParams: Promise<RawSearchParams> }) {
  const raw = await searchParams;
  const role = toRole(raw.rol);
  const params = parseListParams(raw, LIST_CONFIG);
  const page = samplePage(params);

  function renderRoleLink(current: ActorRole) {
    return (
      <a key={current} href={"/muestra?rol=" + current} className={buttonClass("ghost")} aria-current={current === role}>
        {current.replace("rol_", "")}
      </a>
    );
  }

  return (
    <AppShell role={role} user={{ name: "Cuenta de muestra", detail: "sin sesión" }}>
      <PageHeader
        title="Base de presentación"
        description="Componentes compartidos por todas las vistas. Los datos de esta página son de ejemplo."
        action={<button className={buttonClass("primary")}>Acción principal</button>}
      />

      <div className="mt-4 flex flex-wrap gap-2">{ROLES.map(renderRoleLink)}</div>

      <nav className="mt-4 flex flex-wrap gap-2" aria-label="Muestras de patrimonio e incidencias">
        <Link href="/muestra/v03" className={buttonClass("ghost")}>V03 · Ficha de hito</Link>
        <Link href="/muestra/v04/seguridad" className={buttonClass("ghost")}>V04 · Seguridad</Link>
        <Link href="/muestra/v05" className={buttonClass("ghost")}>V05 · Realidad aumentada móvil</Link>
        <Link href="/muestra/v09" className={buttonClass("ghost")}>V09 · Reportar incidencia</Link>
        <Link href="/muestra/v12" className={buttonClass("ghost")}>V12 · Incidencias</Link>
        <Link href="/muestra/v14" className={buttonClass("ghost")}>V14 · Hitos y eventos</Link>
        <Link href="/muestra/v15" className={buttonClass("ghost")}>V15 · Realidad aumentada</Link>
        <Link href="/muestra/v19" className={buttonClass("ghost")}>V19 · Conservación</Link>
        <Link href="/muestra/v13" className={buttonClass("ghost")}>V13 · Territorio</Link>
        <Link href="/muestra/v18/instituciones" className={buttonClass("ghost")}>V18 · Instituciones</Link>
      </nav>

      <DataTable
        basePath="/muestra"
        params={params}
        columns={COLUMNS}
        rows={page.rows}
        total={page.total}
        itemLabel="paradas"
        searchPlaceholder="Buscar parada"
        emptyTitle="No hay paradas con ese nombre"
        emptyText="Prueba con otra búsqueda."
      />

      <div className="mt-8 grid gap-6 xl:grid-cols-[minmax(0,3fr)_minmax(0,2fr)]">
        <section className="rounded-[12px] border border-line bg-surface p-5">
          <WeeklySchedule
            name="horario"
            label="Horario de funcionamiento"
            help="Cada día marcado se guarda como una fila de funciona (RR-33); las franjas de un mismo día no pueden solaparse."
            initialRows={[
              { days: ["lunes", "martes", "miércoles", "jueves", "viernes"], opens: "05:30", closes: "21:00" },
              { days: ["sábado", "domingo"], opens: "07:00", closes: "19:00" },
            ]}
          />
        </section>
        <section className="grid content-start gap-3">
          <Callout tone="info" title="Información">Mensajes de ayuda dentro de un formulario.</Callout>
          <Callout tone="warn" title="Atención">La ruta tiene un tramo con incidencia abierta.</Callout>
          <Callout tone="crit" title="No se pudo guardar">El gestor rechazó la operación.</Callout>
          <div className="flex flex-wrap gap-2">
            <Badge tone="ok" dot>Vigente</Badge>
            <Badge tone="warn" dot>En revisión</Badge>
            <Badge tone="crit" dot>Cerrada</Badge>
            <Badge tone="line">{formatBolivars(1572.5)}</Badge>
            <Badge tone="neutral">{formatDuration(200)}</Badge>
          </div>
        </section>
      </div>
    </AppShell>
  );
}

export default function ShowcasePage({ searchParams }: { searchParams: Promise<RawSearchParams> }) {
  return (
    <Suspense>
      <Showcase searchParams={searchParams} />
    </Suspense>
  );
}
