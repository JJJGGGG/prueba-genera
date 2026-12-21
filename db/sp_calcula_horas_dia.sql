-- Entrega Parte 1: dbo.sp_calcula_horas_dia corregido, con sus índices.
-- Ejecutar después de 01-esquema-y-datos.sql. Se puede repetir. Equivale a las migraciones 04 y 06.
--
-- Correcciones (qué estaba mal -> qué cambió):
--  1. El filtro de Marcacion en el WHERE eliminaba a los ausentes -> pasa al ON del LEFT JOIN.
--  2. Se filtraba por día calendario y se perdían o mezclaban turnos -> ventana con fecha y hora por turno, con márgenes configurables.
--  3. HorasTrabajadas y AtrasoMin devolvían NULL -> devuelven 0.
--  4. CONVERT sobre FechaHora impedía usar índices -> la columna se compara sin funciones.
--  5. Llegar antes daba atraso negativo y se comparaban solo horas -> mínimo 0, con fecha y hora.
--  6. Marcacion solo tenía la clave primaria -> índices al final de este archivo.
--
-- Contrato de salida (NO cambiar nombres ni tipos de columna):
--   TrabajadorId INT · Rut · Nombre · Turno · Entrada DATETIME2 · Salida DATETIME2
--   HorasTrabajadas DECIMAL(5,2) (0.00 si falta entrada o salida) · AtrasoMin INT (0 si no hay atraso) · Estado ('Completo' | 'Sin salida' | 'Ausente')
-- Debe listar a TODOS los trabajadores activos de la empresa que tengan turno asignado ese día, incluidos los ausentes.
-- Prueba: EXEC dbo.sp_calcula_horas_dia @EmpresaId = 1, @Fecha = '2026-09-15';

IF OBJECT_ID('dbo.sp_calcula_horas_dia','P') IS NOT NULL DROP PROCEDURE dbo.sp_calcula_horas_dia;
GO
CREATE PROCEDURE dbo.sp_calcula_horas_dia
    @EmpresaId        INT,
    @Fecha            DATE,
    @GraciaEntradaMin INT = 60,   -- minutos antes del inicio del turno en que se aceptan marcaciones
    @GraciaSalidaMin  INT = 60    -- minutos después del fin del turno en que se aceptan marcaciones
AS
BEGIN
    SET NOCOUNT ON;

    -- Paso 1: trabajadores activos de la empresa con su turno del día, con fecha y hora de inicio y fin.
    WITH TurnoDelDia AS (
        SELECT
            t.TrabajadorId,
            t.Rut,
            t.Nombre,
            tu.Nombre AS Turno,
            DATEADD(MINUTE, DATEDIFF(MINUTE, '00:00', tu.HoraEntrada), CAST(@Fecha AS DATETIME2(0))) AS Inicio,
            DATEADD(MINUTE, DATEDIFF(MINUTE, '00:00', tu.HoraSalida),
                    DATEADD(DAY, CAST(tu.CruzaMedianoche AS INT), CAST(@Fecha AS DATETIME2(0)))) AS Fin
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
            td.Inicio,
            MIN(CASE WHEN m.Tipo = 'E' THEN m.FechaHora END) AS Entrada,
            MAX(CASE WHEN m.Tipo = 'S' THEN m.FechaHora END) AS Salida
        FROM TurnoDelDia td
        -- Corrección 1: el filtro sobre Marcacion estaba en el WHERE y eliminaba a los ausentes; pasa al ON.
        -- Corrección 2: se filtraba por día calendario y se mezclaban turnos; ahora cada turno tiene su ventana.
        -- Corrección 4: CONVERT sobre m.FechaHora impedía usar un índice; la columna se compara sin funciones.
        LEFT JOIN dbo.Marcacion m ON m.TrabajadorId = td.TrabajadorId
            AND m.FechaHora >= DATEADD(MINUTE, -@GraciaEntradaMin, td.Inicio)
            AND m.FechaHora <= DATEADD(MINUTE,  @GraciaSalidaMin,  td.Fin)
        GROUP BY td.TrabajadorId, td.Rut, td.Nombre, td.Turno, td.Inicio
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
        -- Corrección 5: llegar antes daba atraso negativo, y se comparaban solo las horas, sin la fecha.
        CASE WHEN Entrada > Inicio THEN DATEDIFF(MINUTE, Inicio, Entrada) ELSE 0 END AS AtrasoMin,
        CASE
            WHEN Entrada IS NULL THEN 'Ausente'
            WHEN Salida IS NULL THEN 'Sin salida'
            ELSE 'Completo'
        END AS Estado
    FROM Jornada
    ORDER BY Nombre;
END
GO

-- Índices. El de Marcacion es UNIQUE: además impide duplicar (trabajador, fecha y hora, tipo).
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = 'UX_Marcacion_Trabajador_FechaHora_Tipo' AND object_id = OBJECT_ID('dbo.Marcacion'))
    CREATE UNIQUE NONCLUSTERED INDEX UX_Marcacion_Trabajador_FechaHora_Tipo
        ON dbo.Marcacion (TrabajadorId, FechaHora, Tipo);
GO
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = 'IX_TrabajadorTurno_Fecha' AND object_id = OBJECT_ID('dbo.TrabajadorTurno'))
    CREATE NONCLUSTERED INDEX IX_TrabajadorTurno_Fecha
        ON dbo.TrabajadorTurno (Fecha) INCLUDE (TurnoId);
GO
