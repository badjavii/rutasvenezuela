# Separación de cuentas técnicas

Contrato: app_rv_auth solo rol_autenticacion; app_rv cinco roles funcionales no administrativos; app_rv_admin solo rol_administrador. Logins NOINHERIT, NOSUPERUSER, NOCREATEROLE, NOCREATEDB, NOBYPASSRLS, NOREPLICATION. Sin acceso propio al esquema; membresías INHERIT FALSE, SET TRUE, ADMIN FALSE. rv_owner y rv_reader no asumibles. Contraseñas fuera de Git. Verificar privilegios efectivos, cambios de rol permitidos y denegados, y regresión de rutinas. La activación en el entorno de defensa depende del cambio posterior de pools; no fusionar antes de coordinar ambos cambios.

## Implementación

Se crean los tres logins en 00_esquema.sql; se retiran membresías sobrantes y se limitan las restantes. Las pruebas SQL de administración cambian de identidad técnica explícitamente; las pruebas funcionales conservan app_rv. No se cambian las firmas ni se crean cuentas web. Los secretos y el enrutamiento de conexiones se implementarán en el PR dependiente de pools. La aplicación actual no debe desplegarse con este cambio aislado: su único pool aún usa app_rv y las acciones administrativas serán rechazadas. Pendiente CI y revisión.

## Evidencia

Commit de pruebas `24617218` anterior al de implementación `80d0b019`; RED independiente no observado. Estado observado de los pipelines de implementación: [Database (build and SQL tests)](https://github.com/badjavii/rutasvenezuela/actions/runs/47518675544): success; [Documentation quality (SDD and TDD)](https://github.com/badjavii/rutasvenezuela/actions/runs/47518675559): success; [Local defense stack](https://github.com/badjavii/rutasvenezuela/actions/runs/47518675580): in_progress; [Web (lint, typecheck, tests and build)](https://github.com/badjavii/rutasvenezuela/actions/runs/47518675548): success. Revisar también CI del commit documental final. No fusionar sin coordinar pools.
