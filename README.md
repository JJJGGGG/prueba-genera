# Prueba técnica Genera: Control de Asistencia

## Descripción

Solución a la prueba técnica de desarrollador/a .NET: corregir un procedimiento almacenado de control de asistencia y construir en .NET 8 una carga de marcaciones desde CSV. Los datos son ficticios y están en `kit/`.

Estado actual: está el entorno (SQL Server y la app de consola en Docker) con un punto de entrada vacío. Faltan el procedimiento corregido y el importador.

## Requisitos

- Docker con Docker Compose.

No hace falta instalar .NET ni SQL Server: ambos corren en contenedores.

## Supuestos

- No puedo usar SQL Server 2016 en mi desktop Linux, así que uso SQL Server 2022 con compatibilidad 130.
- El enunciado admite Docker como entorno, así que la solución se ejecuta solo con Docker.
- Las marcaciones de un turno se aceptan desde 1 hora antes de su inicio hasta 1 hora después de su fin. Ambos márgenes se cambian con los parámetros `@GraciaEntradaMin` y `@GraciaSalidaMin` (en minutos). Una marcación fuera de ese rango no se considera.
- Una salida sin entrada queda como `Ausente`.
- Las migraciones de `db/migrations/` son la fuente de verdad. `db/sp_calcula_horas_dia.sql` es un consolidado por conveniencia.

## Comandos

Solo para desarrollo. La primera vez hay que hacer antes el paso 1 del setup.

| Qué hace | Comando |
|---|---|
| Levantar SQL Server | `docker compose up -d` |
| Ejecutar la app una vez | `docker compose run --rm app` |
| Reconstruir la imagen tras cambiar el `Dockerfile` | `docker compose build app` |
| Detener, conservando los datos | `docker compose down` |
| Detener y borrar la base | `docker compose down -v` |

## Setup

1. Crear el archivo de entorno y escribir una clave en `MSSQL_SA_PASSWORD` (8 o más caracteres, con mayúsculas, minúsculas y números; sin `;`, `$` ni comillas):

   ```sh
   cp .env.example .env
   ```

2. Con SQL Server levantado (`docker compose up -d`), crear la base `PruebaGenera` en compatibilidad 130. Se hace una vez, y de nuevo solo si se borra el volumen:

   ```sh
   docker compose exec -T sqlserver bash -c '/opt/mssql-tools18/bin/sqlcmd -C -b -U sa -P "$MSSQL_SA_PASSWORD"' < db/init.sql
   ```

La clave queda guardada en el volumen al crearlo. Para cambiarla hay que borrar el volumen, lo que elimina los datos.

### Migraciones

Con la base creada, ejecutar los scripts de `db/migrations/` en orden, una sola vez cada uno:

```sh
# Tablas y datos. OJO: borra y recrea las tablas.
docker compose exec sqlserver bash -c '/opt/mssql-tools18/bin/sqlcmd -C -b -I -U sa -P "$MSSQL_SA_PASSWORD" -d PruebaGenera -i /db/migrations/01-esquema-y-datos.sql'

# Procedimiento original
docker compose exec sqlserver bash -c '/opt/mssql-tools18/bin/sqlcmd -C -b -I -U sa -P "$MSSQL_SA_PASSWORD" -d PruebaGenera -i /db/migrations/02-sp_calcula_horas_dia.sql'

# Opcional: unas 292.000 marcaciones para medir rendimiento. Falla si se repite.
docker compose exec sqlserver bash -c '/opt/mssql-tools18/bin/sqlcmd -C -b -I -U sa -P "$MSSQL_SA_PASSWORD" -d PruebaGenera -i /db/migrations/03-opcional-volumen.sql'

# Correcciones del procedimiento. Se puede repetir.
docker compose exec sqlserver bash -c '/opt/mssql-tools18/bin/sqlcmd -C -b -I -U sa -P "$MSSQL_SA_PASSWORD" -d PruebaGenera -i /db/migrations/04-sp_calcula_horas_dia-correcciones.sql'

# Índices
docker compose exec sqlserver bash -c '/opt/mssql-tools18/bin/sqlcmd -C -b -I -U sa -P "$MSSQL_SA_PASSWORD" -d PruebaGenera -i /db/migrations/06-indices.sql'
```

## Producción

```sh
docker build -t importador:prod .
docker run --rm importador:prod
```

La base de datos de producción va fuera de Docker. La cadena de conexión se entrega en la variable `ConnectionStrings__Default`.

## Rendimiento

Con la migración 03 cargada, mide lecturas y tiempo. Ejecutar antes y después de la 06:

```sh
docker compose exec sqlserver bash -c '/opt/mssql-tools18/bin/sqlcmd -C -b -I -U sa -P "$MSSQL_SA_PASSWORD" -d PruebaGenera -i /db/benchmark.sql'
```

Resultado con 292.021 marcaciones, empresa 3 (200 trabajadores, turno diurno) el 2026-09-14, datos en caché y dos corridas por lado, en un equipo local:

| Métrica | Sin índices | Con índices |
|---|---|---|
| Tiempo total | 97 a 105 ms | 3 a 4 ms |
| Lecturas lógicas en `Marcacion` | 1.348 | 671 |
| Lecturas lógicas en `TrabajadorTurno` | 364 | 3 |

El plan estimado usa `Index Seek` en ambas tablas.

## Correcciones al SP

Por conveniencia, `db/sp_calcula_horas_dia.sql` reúne el procedimiento corregido con sus índices, para ejecutar después de `01-esquema-y-datos.sql`. Las migraciones `04` y `06` muestran los mismos cambios por separado.

1. **Ausentes:** el filtro sobre `Marcacion` estaba en el `WHERE` y eliminaba a quienes no tenían marcaciones. Ahora va en el `ON` del `LEFT JOIN`.
   La razón: el `LEFT JOIN` solo da `NULL` cuando no hay filas que cumplan el `ON`. Como hay filas y se hace el join antes del `WHERE`, el `WHERE` ve que no hay ningún `NULL` y descarta todo.
2. **Turnos que cruzan medianoche:** las marcaciones se filtraban por día calendario y se perdían o se mezclaban con las de otro turno. Ahora cada turno tiene una ventana con fecha y hora, desde su inicio hasta su fin, con los márgenes indicados en los supuestos.
3. **Retornos `NULL`:** `HorasTrabajadas` y `AtrasoMin` devolvían `NULL` cuando faltaban marcaciones. Con `ISNULL(..., 0)` devuelven 0, como pide el contrato.
4. **Uso de índices:** `CONVERT` sobre `FechaHora` impedía buscar por índice. La columna ahora se compara sin funciones.
5. **Atraso:** llegar antes daba minutos negativos y ahora da 0. Se calcula con fecha y hora, así que sirve aunque se llegue pasada la medianoche.
6. **Índices:** `Marcacion` solo tenía la clave primaria y se recorría completa. `06-indices.sql` crea un índice por `(TrabajadorId, FechaHora, Tipo)`, que además es `UNIQUE` para impedir marcaciones duplicadas, y otro por `TrabajadorTurno.Fecha`.

## Uso de IA

## Pruebas

Pruebas SQL del procedimiento (requieren las migraciones). Cada una carga sus propios datos en una transacción que se revierte, así que la base queda igual:

```sh
docker compose exec sqlserver bash -c '/opt/mssql-tools18/bin/sqlcmd -C -b -I -W -U sa -P "$MSSQL_SA_PASSWORD" -d PruebaGenera -i /db/tests/test_sp_calcula_horas_dia.sql'
```

Aún no hay pruebas unitarias en C#.
