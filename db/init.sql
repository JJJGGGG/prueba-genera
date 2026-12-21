-- Se ejecuta a mano una vez (y de nuevo solo si se borra el volumen):
-- docker compose exec -T sqlserver bash -c '/opt/mssql-tools18/bin/sqlcmd -C -b -U sa -P "$MSSQL_SA_PASSWORD"' < db/init.sql
IF DB_ID(N'PruebaGenera') IS NULL
    CREATE DATABASE PruebaGenera;
GO
ALTER DATABASE PruebaGenera SET COMPATIBILITY_LEVEL = 130;
GO
