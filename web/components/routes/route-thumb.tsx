// Miniatura decorativa de una ruta, como en el prototipo. No representa el trazado
// real: el modelo no guarda geometría de la ruta. El dibujo se elige con el nombre
// para que la misma ruta siempre se vea igual.

const PATHS = [
  "M14 70 L40 52 L62 62 L86 34 L118 24",
  "M14 30 L38 46 L64 40 L92 64 L118 70",
  "M16 62 L44 66 L58 40 L90 44 L116 20",
  "M14 46 L44 30 L70 56 L98 50 L118 30",
];

function pickPath(name: string): string {
  let total = 0;
  for (let index = 0; index < name.length; index += 1) {
    total += name.charCodeAt(index);
  }
  return PATHS[total % PATHS.length];
}

function pathNodes(path: string): number[][] {
  const numbers = path.replace(/[ML]/g, "").trim().split(/\s+/);
  const nodes: number[][] = [];
  for (let index = 0; index + 1 < numbers.length; index += 2) {
    nodes.push([Number(numbers[index]), Number(numbers[index + 1])]);
  }
  return nodes;
}

export function RouteThumb({ name }: { name: string }) {
  const path = pickPath(name);
  const nodes = pathNodes(path);

  function renderNode(node: number[], index: number) {
    const isEnd = index === 0 || index === nodes.length - 1;
    let radius = 3;
    let fill = "#fff";
    if (isEnd) {
      radius = 4;
      fill = "#1B1D1C";
    }
    return <circle key={index} cx={node[0]} cy={node[1]} r={radius} fill={fill} stroke="#1B1D1C" strokeWidth={1.4} />;
  }

  return (
    <svg aria-hidden="true" viewBox="0 0 132 92" preserveAspectRatio="xMidYMid slice" className="block h-[92px] w-[132px] flex-none overflow-hidden rounded-[10px]">
      <rect width="132" height="92" fill="#EFEDE6" />
      <g stroke="#E2DED5" strokeWidth="5">
        <path d="M0 20H132M0 50H132M0 80H132M30 0V92M70 0V92M110 0V92" />
      </g>
      <path d={path} fill="none" stroke="#1D5C4A" strokeWidth="2.5" strokeLinejoin="round" strokeLinecap="round" />
      {nodes.map(renderNode)}
    </svg>
  );
}
