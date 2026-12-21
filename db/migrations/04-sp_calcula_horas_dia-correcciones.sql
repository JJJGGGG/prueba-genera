-- Migración 04: correcciones de lógica de dbo.sp_calcula_horas_dia (parte de la copia del 02)
-- Contrato de salida (NO cambiar nombres ni tipos de columna):
--   TrabajadorId INT · Rut · Nombre · Turno · Entrada DATETIME2 · Salida DATETIME2
--   HorasTrabajadas DECIMAL(5,2) (0.00 si falta entrada o salida) · AtrasoMin INT (0 si no hay atraso) · Estado ('Completo' | 'Sin salida' | 'Ausente')
-- Debe listar a TODOS los trabajadores activos de la empresa que tengan turno asignado ese día, incluidos los ausentes.
-- Prueba: EXEC dbo.sp_calcula_horas_dia @EmpresaId = 1, @Fecha = '2026-09-15';

ALTER PROCEDURE dbo.sp_calcula_horas_dia
    @EmpresaId INT,
    @Fecha     DATE
AS
BEGIN
    SET NOCOUNT ON;

    -- Paso 1: trabajadores activos de la empresa con su turno del día.
    WITH TurnoDelDia AS (
        SELECT
            t.TrabajadorId,
            t.Rut,
            t.Nombre,
            tu.Nombre AS Turno,
            tu.HoraEntrada,
            tu.CruzaMedianoche
        FROM dbo.Trabajador t
        INNER JOIN dbo.TrabajadorTurno tt ON tt.TrabajadorId = t.TrabajadorId AND tt.Fecha = @Fecha
        INNER JOIN dbo.Turno tu           ON tu.TurnoId = tt.TurnoId
        WHERE t.EmpresaId = @EmpresaId
          AND t.Activo = 1
    ),
    -- Paso 2: entrada y salida de cada uno según sus marcaciones.
    Jornada AS (
        SELECT
            td.TrabajadorId,
            td.Rut,
            td.Nombre,
            td.Turno,
            td.HoraEntrada,
            MIN(CASE WHEN m.Tipo = 'E' THEN m.FechaHora END) AS Entrada,
            MAX(CASE WHEN m.Tipo = 'S' THEN m.FechaHora END) AS Salida
        FROM TurnoDelDia td
        -- Corrección 1: el filtro sobre Marcacion estaba en el WHERE y eliminaba a los ausentes; pasa al ON.
        -- Corrección 2: se filtraba todo por @Fecha; en turnos que cruzan medianoche la salida es del día siguiente.
        LEFT JOIN dbo.Marcacion m ON m.TrabajadorId = td.TrabajadorId
            AND (   (m.Tipo = 'E' AND CONVERT(VARCHAR(10), m.FechaHora, 112) = CONVERT(VARCHAR(10), @Fecha, 112))
                 OR (m.Tipo = 'S' AND CONVERT(VARCHAR(10), m.FechaHora, 112)
                                    = CONVERT(VARCHAR(10), DATEADD(DAY, CAST(td.CruzaMedianoche AS INT), @Fecha), 112)))
        GROUP BY td.TrabajadorId, td.Rut, td.Nombre, td.Turno, td.HoraEntrada
    )
    -- Paso 3: valores calculados a partir de la jornada.
    SELECT
        TrabajadorId,
        Rut,
        Nombre,
        Turno,
        Entrada,
        Salida,
        -- Corrección 3: devolvía NULL en los retornos numéricos; el contrato pide 0.
        CAST(ISNULL(DATEDIFF(MINUTE, Entrada, Salida) / 60.0, 0) AS DECIMAL(5,2)) AS HorasTrabajadas,
        ISNULL(DATEDIFF(MINUTE, HoraEntrada, CAST(Entrada AS TIME)), 0) AS AtrasoMin,
        CASE
            WHEN Entrada IS NULL THEN 'Ausente'
            WHEN Salida IS NULL THEN 'Sin salida'
            ELSE 'Completo'
        END AS Estado
    FROM Jornada
    ORDER BY Nombre;
END
GO
