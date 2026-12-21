-- Migración 06: índices para dbo.sp_calcula_horas_dia.

-- Busca las marcaciones de un trabajador dentro de la ventana del turno; Tipo evita volver a la tabla.
-- UNIQUE además impide duplicar (trabajador, fecha y hora, tipo), como exige la carga de marcaciones.
CREATE UNIQUE NONCLUSTERED INDEX UX_Marcacion_Trabajador_FechaHora_Tipo
    ON dbo.Marcacion (TrabajadorId, FechaHora, Tipo);
GO

-- La clave primaria empieza por TrabajadorId y no sirve para buscar por fecha.
CREATE NONCLUSTERED INDEX IX_TrabajadorTurno_Fecha
    ON dbo.TrabajadorTurno (Fecha) INCLUDE (TurnoId);
GO
