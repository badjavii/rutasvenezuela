# Guía de documentación : RutasVenezuela

Este directorio contiene las guías operativas y la documentación derivada del proyecto. Para leer el informe académico íntegro, usa [references/first-delivery.md](../references/first-delivery.md). Para conocer la propuesta y las especificaciones del dominio, consulta [especificaciones SDD](../specs/README.md).

## Cómo orientarse

| Si quieres… | Comienza por… | Después consulta… |
|---|---|---|
| Saber cómo abordamos la implementación, quién hace qué y en qué orden | [Guía de implementación](project/implementation-guide.md) | [Plan de entrega](project/delivery-plan.md) |
| Entender el sistema y las capas | [Arquitectura](architecture.md) | [Contratos por capa](development/layer-contracts.md) |
| Diseñar autenticación y autorización | [Contrato de seguridad](development/security.md) | [Casos de seguridad](testing/security-cases.csv) |
| Crear tablas y rutinas | [Convenciones de base de datos](development/database-conventions.md) | [Catálogo RR](requirements/relational-rules.md) |
| Encontrar qué requisito corresponde a una HU, RR o pantalla | [Mapa de trazabilidad](requirements/traceability.md) | [Matriz detallada](requirements/traceability-detailed.csv) |
| Leer las fuentes originales | [Referencias](../references/README.md) | [Informe íntegro](../references/first-delivery.md) |
| Programar en Next.js y TypeScript | [Guía de legibilidad](development/typescript-style-guide.md) | [Contratos por capa](development/layer-contracts.md) |
| Especificar una funcionalidad | [Guía SDD](development/sdd-guide.md) | [especificaciones SDD](../specs/README.md) |
| Preparar o ejecutar pruebas | [Guía TDD](development/tdd-guide.md) | [Casos de prueba](testing/) |
| Trabajar con ramas o abrir un PR | [Git workflow](development/git-workflow.md) | [Plantilla de PR](../.github/pull_request_template.md) |
| Consultar las ramas del equipo | [Registro de ramas](project/branch-ledger.csv) | [README de trazabilidad](../templates/branch-readme.md) |
| Revisar el alcance y la entrega | [Plan de entrega](project/delivery-plan.md) | [Observaciones del ERE](project/ere-feedback.md) |

## Estructura

```text
docs/
├── README.md                         # Índice de lectura
├── architecture.md                   # Arquitectura general
├── development/
│   ├── git-workflow.md               # Ramas, commits, PR y tags
│   ├── sdd-guide.md                  # Uso de plantillas SDD
│   ├── tdd-guide.md                  # Método de pruebas
│   ├── layer-contracts.md            # Contratos entre capas
│   └── database-conventions.md       # Esquema, nombres y orden de scripts
├── requirements/
│   ├── traceability.md               # Mapa agrupado
│   ├── traceability.csv
│   ├── traceability-detailed.csv      # HU → capacidad SDD
│   ├── acceptance-criteria.md        # Criterios originales extraídos
│   ├── relational-rules.md           # RR en lenguaje natural
│   └── relational-rules.csv
├── testing/
│   ├── acceptance-cases.csv
│   ├── database-cases.csv
│   ├── interface-cases.csv
│   └── integration-cases.csv
└── project/
    ├── implementation-guide.md
    ├── delivery-plan.md
    ├── ere-feedback.md
    └── decisions.md
```

## Fuente de verdad y estado

1. **Informe académico original:** contiene reglas, modelo relacional validado e historias. No reinterpretarlo silenciosamente.
2. **Trazabilidad:** vincula códigos académicos con capacidades, responsables y pruebas; sus asociaciones RR↔HU requieren revisión.
3. **SDD:** describe comportamientos observables propuestos, todavía pendientes de revisión humana.
4. **TDD:** planifica casos; no representa pruebas ejecutadas.

El contenido se redacta en español. Los identificadores de archivos, ramas, commits y PR siguen convenciones técnicas en inglés.

Para preparar el entorno PostgreSQL alojado, consultar [configuración de Supabase](development/supabase-setup.md).

- [Estándar de documentación de código (Doxygen/JSDoc)](development/code-documentation-guide.md)

- [Despliegue y perfiles local/Supabase](development/deployment.md)
- [Convenciones documentales SQL e identificadores SDD](development/sql-documentation.md)
