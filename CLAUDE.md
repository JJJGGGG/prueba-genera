# Prueba técnica Genera

Enunciado: PDF en la raíz (local, no se sube). Datos y scripts de partida: `kit/`.

## Comandos y checks

- Antes de cada commit: `docker compose config -q`.
- No hay dotnet en el equipo: todo compila y corre en contenedores.
- `docker compose up -d`, `docker compose run --rm app` y `docker build -t importador:prod .` los ejecuta el usuario; dar el comando y esperar el resultado.
- Pruebas del procedimiento: `db/tests/test_sp_calcula_horas_dia.sql` (comando en el README). Pruebas unitarias en C#: `docker compose run --rm tests` (lo ejecuta el usuario).

## Decisiones tomadas

- SQL Server 2022 (no hay imagen Linux de 2016) con la base en compatibilidad 130. El nivel 130 no bloquea funciones nuevas: no usar `TRIM`, `STRING_AGG` ni `CREATE OR ALTER`.
- La base se crea a mano con `db/init.sql`, no desde el compose.
- Los scripts `db/migrations/NN-*.sql` son migraciones que se ejecutan a mano y en orden. Los cambios al procedimiento van en `db/migrations/04-*.sql` con `ALTER PROCEDURE`; no se editan las anteriores.
- `kit/` no se modifica.
- Las migraciones son la fuente de verdad. `db/sp_calcula_horas_dia.sql` es un consolidado por conveniencia (04 + 06); si cambian, actualizarlo.
- Un solo `Dockerfile` con etapas `dev`, `build` y `prod`, sin etapa base. `prod` va al final.
- `docker compose up` levanta solo SQL Server. La app tiene perfil y se ejecuta con `docker compose run --rm app`: corre una vez y termina.
- Docker Compose es solo para local; en producción la base va fuera de Docker.
- La cadena de conexión va en `ConnectionStrings__Default`, definida en `.env`. Nunca subir `.env` ni claves.
- La configuración local debe tomar decisiones que también sirvan en producción.

## Flujo de git

- Una rama por cambio y PR a `main`; nada directo a `main`.
- Commits pequeños.
- Sin push hasta que el usuario pruebe el cambio y lo pida.
- No subir el PDF del enunciado.
