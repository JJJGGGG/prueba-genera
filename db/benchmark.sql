-- Mide lecturas y tiempo del procedimiento. Requiere la migración 03 (volumen).
-- La empresa 3 tiene 200 trabajadores con marcaciones hasta el 2026-09-14.
SET NOCOUNT ON;
SELECT COUNT(*) AS Marcaciones FROM dbo.Marcacion;
SELECT name AS IndicesEnMarcacion FROM sys.indexes WHERE object_id = OBJECT_ID('dbo.Marcacion');

CREATE TABLE #r (TrabajadorId INT, Rut VARCHAR(12), Nombre NVARCHAR(100), Turno NVARCHAR(50),
    Entrada DATETIME2(0), Salida DATETIME2(0), HorasTrabajadas DECIMAL(5,2), AtrasoMin INT, Estado VARCHAR(10));

-- Primera ejecución sin medir, para dejar datos y plan en caché.
INSERT #r EXEC dbo.sp_calcula_horas_dia @EmpresaId = 3, @Fecha = '2026-09-14';

SET STATISTICS IO ON;
SET STATISTICS TIME ON;
INSERT #r EXEC dbo.sp_calcula_horas_dia @EmpresaId = 3, @Fecha = '2026-09-14';
