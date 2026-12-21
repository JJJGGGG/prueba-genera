-- Pruebas de dbo.sp_calcula_horas_dia.
-- Cada prueba borra las tablas y carga sus datos dentro de una transacción que termina en ROLLBACK,
-- así que los datos de la base no cambian. Ejecutar con sqlcmd -b -I.
SET NOCOUNT ON;
SET XACT_ABORT ON;
GO
CREATE TABLE #Esperado (
    TrabajadorId INT, Rut VARCHAR(12), Nombre NVARCHAR(100), Turno NVARCHAR(50),
    Entrada DATETIME2(0), Salida DATETIME2(0), HorasTrabajadas DECIMAL(5,2), AtrasoMin INT, Estado VARCHAR(10));
SELECT * INTO #Real FROM #Esperado;
CREATE TABLE #Resultado (Prueba NVARCHAR(100), Ok BIT);
GO
CREATE PROCEDURE #preparar AS
BEGIN
    DELETE FROM dbo.Marcacion;
    DELETE FROM dbo.TrabajadorTurno;
    DELETE FROM dbo.Trabajador;
    DELETE FROM dbo.Turno;
    DELETE FROM dbo.Empresa;

    INSERT dbo.Empresa (EmpresaId, Nombre) VALUES (1, N'Empresa Prueba');
    INSERT dbo.Turno (TurnoId, Nombre, HoraEntrada, HoraSalida, CruzaMedianoche) VALUES
        (1, N'Diurno', '08:00', '17:00', 0), (2, N'Nocturno', '22:00', '06:00', 1),
        (3, N'Madrugada', '00:00', '08:00', 0);
    INSERT dbo.Trabajador (TrabajadorId, EmpresaId, Rut, Nombre, Activo) VALUES
        (1, 1, '12345678-5', N'Ana Prueba', 1), (2, 1, '9876543-3', N'Bruno Prueba', 1);
END
GO
CREATE PROCEDURE #comparar @Prueba NVARCHAR(100), @Ok BIT OUTPUT, @GraciaSalidaMin INT = 60, @GraciaEntradaMin INT = 60 AS
BEGIN
    INSERT #Real EXEC dbo.sp_calcula_horas_dia @EmpresaId = 1, @Fecha = '2026-09-15',
        @GraciaSalidaMin = @GraciaSalidaMin, @GraciaEntradaMin = @GraciaEntradaMin;

    SET @Ok = 1;
    IF (SELECT COUNT(*) FROM #Real) <> (SELECT COUNT(*) FROM #Esperado)
       OR EXISTS (SELECT * FROM #Esperado EXCEPT SELECT * FROM #Real)
       OR EXISTS (SELECT * FROM #Real EXCEPT SELECT * FROM #Esperado)
    BEGIN
        SET @Ok = 0;
        PRINT N'FALLA: ' + @Prueba;
        SELECT 'esperado' AS Origen, TrabajadorId, Entrada, Salida, HorasTrabajadas, AtrasoMin, Estado FROM #Esperado
        UNION ALL
        SELECT 'obtenido', TrabajadorId, Entrada, Salida, HorasTrabajadas, AtrasoMin, Estado FROM #Real
        ORDER BY TrabajadorId, Origen;
    END
END
GO
-- 01. Atraso 0: llega justo a la hora, 9 horas
DECLARE @Ok BIT;
BEGIN TRANSACTION;
EXEC #preparar;
INSERT dbo.TrabajadorTurno (TrabajadorId, Fecha, TurnoId) VALUES
    (1, '2026-09-15', 1);
INSERT dbo.Marcacion (TrabajadorId, FechaHora, Tipo, Origen) VALUES
    (1, '2026-09-15 08:00:00', 'E', 'TEST'),
    (1, '2026-09-15 17:00:00', 'S', 'TEST');
INSERT #Esperado VALUES
    (1, '12345678-5', N'Ana Prueba', N'Diurno', '2026-09-15 08:00:00', '2026-09-15 17:00:00', 9.00, 0, 'Completo');
EXEC #comparar N'01. Atraso 0: llega justo a la hora, 9 horas', @Ok OUTPUT;
ROLLBACK TRANSACTION;
INSERT #Resultado VALUES (N'01. Atraso 0: llega justo a la hora, 9 horas', @Ok);
GO
-- 02. Atraso positivo: llega 20 minutos tarde
DECLARE @Ok BIT;
BEGIN TRANSACTION;
EXEC #preparar;
INSERT dbo.TrabajadorTurno (TrabajadorId, Fecha, TurnoId) VALUES
    (1, '2026-09-15', 1);
INSERT dbo.Marcacion (TrabajadorId, FechaHora, Tipo, Origen) VALUES
    (1, '2026-09-15 08:20:00', 'E', 'TEST'),
    (1, '2026-09-15 17:00:00', 'S', 'TEST');
INSERT #Esperado VALUES
    (1, '12345678-5', N'Ana Prueba', N'Diurno', '2026-09-15 08:20:00', '2026-09-15 17:00:00', 8.67, 20, 'Completo');
EXEC #comparar N'02. Atraso positivo: llega 20 minutos tarde', @Ok OUTPUT;
ROLLBACK TRANSACTION;
INSERT #Resultado VALUES (N'02. Atraso positivo: llega 20 minutos tarde', @Ok);
GO
-- 03. Llega antes en turno diurno: atraso 0
DECLARE @Ok BIT;
BEGIN TRANSACTION;
EXEC #preparar;
INSERT dbo.TrabajadorTurno (TrabajadorId, Fecha, TurnoId) VALUES
    (1, '2026-09-15', 1);
INSERT dbo.Marcacion (TrabajadorId, FechaHora, Tipo, Origen) VALUES
    (1, '2026-09-15 07:50:00', 'E', 'TEST'),
    (1, '2026-09-15 17:00:00', 'S', 'TEST');
INSERT #Esperado VALUES
    (1, '12345678-5', N'Ana Prueba', N'Diurno', '2026-09-15 07:50:00', '2026-09-15 17:00:00', 9.17, 0, 'Completo');
EXEC #comparar N'03. Llega antes en turno diurno: atraso 0', @Ok OUTPUT;
ROLLBACK TRANSACTION;
INSERT #Resultado VALUES (N'03. Llega antes en turno diurno: atraso 0', @Ok);
GO
-- 04. Llega antes en turno nocturno (antes de medianoche): atraso 0
DECLARE @Ok BIT;
BEGIN TRANSACTION;
EXEC #preparar;
INSERT dbo.TrabajadorTurno (TrabajadorId, Fecha, TurnoId) VALUES
    (1, '2026-09-15', 2);
INSERT dbo.Marcacion (TrabajadorId, FechaHora, Tipo, Origen) VALUES
    (1, '2026-09-15 21:55:00', 'E', 'TEST'),
    (1, '2026-09-16 06:00:00', 'S', 'TEST');
INSERT #Esperado VALUES
    (1, '12345678-5', N'Ana Prueba', N'Nocturno', '2026-09-15 21:55:00', '2026-09-16 06:00:00', 8.08, 0, 'Completo');
EXEC #comparar N'04. Llega antes en turno nocturno (antes de medianoche): atraso 0', @Ok OUTPUT;
ROLLBACK TRANSACTION;
INSERT #Resultado VALUES (N'04. Llega antes en turno nocturno (antes de medianoche): atraso 0', @Ok);
GO
-- 05. Pasa de día: horas y atraso en turno nocturno
DECLARE @Ok BIT;
BEGIN TRANSACTION;
EXEC #preparar;
INSERT dbo.TrabajadorTurno (TrabajadorId, Fecha, TurnoId) VALUES
    (1, '2026-09-15', 2);
INSERT dbo.Marcacion (TrabajadorId, FechaHora, Tipo, Origen) VALUES
    (1, '2026-09-15 22:10:00', 'E', 'TEST'),
    (1, '2026-09-16 06:02:00', 'S', 'TEST');
INSERT #Esperado VALUES
    (1, '12345678-5', N'Ana Prueba', N'Nocturno', '2026-09-15 22:10:00', '2026-09-16 06:02:00', 7.87, 10, 'Completo');
EXEC #comparar N'05. Pasa de día: horas y atraso en turno nocturno', @Ok OUTPUT;
ROLLBACK TRANSACTION;
INSERT #Resultado VALUES (N'05. Pasa de día: horas y atraso en turno nocturno', @Ok);
GO
-- 06. Sin marcas ese día, pero sí otros: ausente con 0 horas y 0 atraso
DECLARE @Ok BIT;
BEGIN TRANSACTION;
EXEC #preparar;
INSERT dbo.TrabajadorTurno (TrabajadorId, Fecha, TurnoId) VALUES
    (1, '2026-09-14', 1), (1, '2026-09-15', 1), (1, '2026-09-16', 1);
INSERT dbo.Marcacion (TrabajadorId, FechaHora, Tipo, Origen) VALUES
    (1, '2026-09-14 08:00:00', 'E', 'TEST'),
    (1, '2026-09-14 17:00:00', 'S', 'TEST'),
    (1, '2026-09-16 08:00:00', 'E', 'TEST'),
    (1, '2026-09-16 17:00:00', 'S', 'TEST');
INSERT #Esperado VALUES
    (1, '12345678-5', N'Ana Prueba', N'Diurno', NULL, NULL, 0.00, 0, 'Ausente');
EXEC #comparar N'06. Sin marcas ese día, pero sí otros: ausente con 0 horas y 0 atraso', @Ok OUTPUT;
ROLLBACK TRANSACTION;
INSERT #Resultado VALUES (N'06. Sin marcas ese día, pero sí otros: ausente con 0 horas y 0 atraso', @Ok);
GO
-- 07. Solo entrada ese día: sin salida con 0 horas
DECLARE @Ok BIT;
BEGIN TRANSACTION;
EXEC #preparar;
INSERT dbo.TrabajadorTurno (TrabajadorId, Fecha, TurnoId) VALUES
    (1, '2026-09-15', 1), (1, '2026-09-16', 1);
INSERT dbo.Marcacion (TrabajadorId, FechaHora, Tipo, Origen) VALUES
    (1, '2026-09-15 08:00:00', 'E', 'TEST'),
    (1, '2026-09-16 17:00:00', 'S', 'TEST');
INSERT #Esperado VALUES
    (1, '12345678-5', N'Ana Prueba', N'Diurno', '2026-09-15 08:00:00', NULL, 0.00, 0, 'Sin salida');
EXEC #comparar N'07. Solo entrada ese día: sin salida con 0 horas', @Ok OUTPUT;
ROLLBACK TRANSACTION;
INSERT #Resultado VALUES (N'07. Solo entrada ese día: sin salida con 0 horas', @Ok);
GO
-- 08. No mezcla marcas de dos personas
DECLARE @Ok BIT;
BEGIN TRANSACTION;
EXEC #preparar;
INSERT dbo.TrabajadorTurno (TrabajadorId, Fecha, TurnoId) VALUES
    (1, '2026-09-15', 1), (2, '2026-09-15', 1);
INSERT dbo.Marcacion (TrabajadorId, FechaHora, Tipo, Origen) VALUES
    (1, '2026-09-15 08:00:00', 'E', 'TEST'),
    (2, '2026-09-15 08:30:00', 'E', 'TEST'),
    (2, '2026-09-15 18:00:00', 'S', 'TEST');
INSERT #Esperado VALUES
    (1, '12345678-5', N'Ana Prueba', N'Diurno', '2026-09-15 08:00:00', NULL, 0.00, 0, 'Sin salida'),
    (2, '9876543-3', N'Bruno Prueba', N'Diurno', '2026-09-15 08:30:00', '2026-09-15 18:00:00', 9.50, 30, 'Completo');
EXEC #comparar N'08. No mezcla marcas de dos personas', @Ok OUTPUT;
ROLLBACK TRANSACTION;
INSERT #Resultado VALUES (N'08. No mezcla marcas de dos personas', @Ok);
GO
-- 09. No mezcla con marcas anteriores ni posteriores de la persona
DECLARE @Ok BIT;
BEGIN TRANSACTION;
EXEC #preparar;
INSERT dbo.TrabajadorTurno (TrabajadorId, Fecha, TurnoId) VALUES
    (1, '2026-09-14', 1), (1, '2026-09-15', 1), (1, '2026-09-16', 1);
INSERT dbo.Marcacion (TrabajadorId, FechaHora, Tipo, Origen) VALUES
    (1, '2026-09-14 07:00:00', 'E', 'TEST'),
    (1, '2026-09-14 19:00:00', 'S', 'TEST'),
    (1, '2026-09-15 08:00:00', 'E', 'TEST'),
    (1, '2026-09-15 17:00:00', 'S', 'TEST'),
    (1, '2026-09-16 07:00:00', 'E', 'TEST'),
    (1, '2026-09-16 19:00:00', 'S', 'TEST');
INSERT #Esperado VALUES
    (1, '12345678-5', N'Ana Prueba', N'Diurno', '2026-09-15 08:00:00', '2026-09-15 17:00:00', 9.00, 0, 'Completo');
EXEC #comparar N'09. No mezcla con marcas anteriores ni posteriores de la persona', @Ok OUTPUT;
ROLLBACK TRANSACTION;
INSERT #Resultado VALUES (N'09. No mezcla con marcas anteriores ni posteriores de la persona', @Ok);
GO
-- 10. Turno nocturno seguido de otro nocturno
DECLARE @Ok BIT;
BEGIN TRANSACTION;
EXEC #preparar;
INSERT dbo.TrabajadorTurno (TrabajadorId, Fecha, TurnoId) VALUES
    (1, '2026-09-15', 2), (1, '2026-09-16', 2);
INSERT dbo.Marcacion (TrabajadorId, FechaHora, Tipo, Origen) VALUES
    (1, '2026-09-15 22:00:00', 'E', 'TEST'),
    (1, '2026-09-16 06:00:00', 'S', 'TEST'),
    (1, '2026-09-16 22:00:00', 'E', 'TEST'),
    (1, '2026-09-17 06:00:00', 'S', 'TEST');
INSERT #Esperado VALUES
    (1, '12345678-5', N'Ana Prueba', N'Nocturno', '2026-09-15 22:00:00', '2026-09-16 06:00:00', 8.00, 0, 'Completo');
EXEC #comparar N'10. Turno nocturno seguido de otro nocturno', @Ok OUTPUT;
ROLLBACK TRANSACTION;
INSERT #Resultado VALUES (N'10. Turno nocturno seguido de otro nocturno', @Ok);
GO
-- 11. Turno nocturno seguido de un turno diurno al día siguiente
DECLARE @Ok BIT;
BEGIN TRANSACTION;
EXEC #preparar;
INSERT dbo.TrabajadorTurno (TrabajadorId, Fecha, TurnoId) VALUES
    (1, '2026-09-15', 2), (1, '2026-09-16', 1);
INSERT dbo.Marcacion (TrabajadorId, FechaHora, Tipo, Origen) VALUES
    (1, '2026-09-15 22:00:00', 'E', 'TEST'),
    (1, '2026-09-16 06:00:00', 'S', 'TEST'),
    (1, '2026-09-16 08:00:00', 'E', 'TEST'),
    (1, '2026-09-16 17:00:00', 'S', 'TEST');
INSERT #Esperado VALUES
    (1, '12345678-5', N'Ana Prueba', N'Nocturno', '2026-09-15 22:00:00', '2026-09-16 06:00:00', 8.00, 0, 'Completo');
EXEC #comparar N'11. Turno nocturno seguido de un turno diurno al día siguiente', @Ok OUTPUT;
ROLLBACK TRANSACTION;
INSERT #Resultado VALUES (N'11. Turno nocturno seguido de un turno diurno al día siguiente', @Ok);
GO
-- 12. Sin salida en diurno: no toma la salida del nocturno de la noche anterior
DECLARE @Ok BIT;
BEGIN TRANSACTION;
EXEC #preparar;
INSERT dbo.TrabajadorTurno (TrabajadorId, Fecha, TurnoId) VALUES
    (1, '2026-09-14', 2), (1, '2026-09-15', 1);
INSERT dbo.Marcacion (TrabajadorId, FechaHora, Tipo, Origen) VALUES
    (1, '2026-09-14 22:00:00', 'E', 'TEST'),
    (1, '2026-09-15 06:00:00', 'S', 'TEST'),
    (1, '2026-09-15 08:00:00', 'E', 'TEST');
INSERT #Esperado VALUES
    (1, '12345678-5', N'Ana Prueba', N'Diurno', '2026-09-15 08:00:00', NULL, 0.00, 0, 'Sin salida');
EXEC #comparar N'12. Sin salida en diurno: no toma la salida del nocturno de la noche anterior', @Ok OUTPUT;
ROLLBACK TRANSACTION;
INSERT #Resultado VALUES (N'12. Sin salida en diurno: no toma la salida del nocturno de la noche anterior', @Ok);
GO
-- 13. Turno nocturno: llega después de medianoche
DECLARE @Ok BIT;
BEGIN TRANSACTION;
EXEC #preparar;
INSERT dbo.TrabajadorTurno (TrabajadorId, Fecha, TurnoId) VALUES
    (1, '2026-09-15', 2);
INSERT dbo.Marcacion (TrabajadorId, FechaHora, Tipo, Origen) VALUES
    (1, '2026-09-16 00:30:00', 'E', 'TEST'),
    (1, '2026-09-16 06:00:00', 'S', 'TEST');
INSERT #Esperado VALUES
    (1, '12345678-5', N'Ana Prueba', N'Nocturno', '2026-09-16 00:30:00', '2026-09-16 06:00:00', 5.50, 150, 'Completo');
EXEC #comparar N'13. Turno nocturno: llega después de medianoche', @Ok OUTPUT;
ROLLBACK TRANSACTION;
INSERT #Resultado VALUES (N'13. Turno nocturno: llega después de medianoche', @Ok);
GO
-- 14. Turno diurno: salida fuera del margen, no se toma
DECLARE @Ok BIT;
BEGIN TRANSACTION;
EXEC #preparar;
INSERT dbo.TrabajadorTurno (TrabajadorId, Fecha, TurnoId) VALUES
    (1, '2026-09-15', 1);
INSERT dbo.Marcacion (TrabajadorId, FechaHora, Tipo, Origen) VALUES
    (1, '2026-09-15 08:00:00', 'E', 'TEST'),
    (1, '2026-09-16 00:30:00', 'S', 'TEST');
INSERT #Esperado VALUES
    (1, '12345678-5', N'Ana Prueba', N'Diurno', '2026-09-15 08:00:00', NULL, 0.00, 0, 'Sin salida');
EXEC #comparar N'14. Turno diurno: salida fuera del margen, no se toma', @Ok OUTPUT;
ROLLBACK TRANSACTION;
INSERT #Resultado VALUES (N'14. Turno diurno: salida fuera del margen, no se toma', @Ok);
GO
-- 15. Salida sin entrada: ausente
DECLARE @Ok BIT;
BEGIN TRANSACTION;
EXEC #preparar;
INSERT dbo.TrabajadorTurno (TrabajadorId, Fecha, TurnoId) VALUES
    (1, '2026-09-15', 1);
INSERT dbo.Marcacion (TrabajadorId, FechaHora, Tipo, Origen) VALUES
    (1, '2026-09-15 17:00:00', 'S', 'TEST');
INSERT #Esperado VALUES
    (1, '12345678-5', N'Ana Prueba', N'Diurno', NULL, '2026-09-15 17:00:00', 0.00, 0, 'Ausente');
EXEC #comparar N'15. Salida sin entrada: ausente', @Ok OUTPUT;
ROLLBACK TRANSACTION;
INSERT #Resultado VALUES (N'15. Salida sin entrada: ausente', @Ok);
GO
-- 16. Turno a las 00:00: llega antes, el día anterior (período de gracia)
DECLARE @Ok BIT;
BEGIN TRANSACTION;
EXEC #preparar;
INSERT dbo.TrabajadorTurno (TrabajadorId, Fecha, TurnoId) VALUES
    (1, '2026-09-15', 3);
INSERT dbo.Marcacion (TrabajadorId, FechaHora, Tipo, Origen) VALUES
    (1, '2026-09-14 23:50:00', 'E', 'TEST'),
    (1, '2026-09-15 08:00:00', 'S', 'TEST');
INSERT #Esperado VALUES
    (1, '12345678-5', N'Ana Prueba', N'Madrugada', '2026-09-14 23:50:00', '2026-09-15 08:00:00', 8.17, 0, 'Completo');
EXEC #comparar N'16. Turno a las 00:00: llega antes, el día anterior (período de gracia)', @Ok OUTPUT;
ROLLBACK TRANSACTION;
INSERT #Resultado VALUES (N'16. Turno a las 00:00: llega antes, el día anterior (período de gracia)', @Ok);
GO
-- 17. Turno diurno: sale después de medianoche, con margen de salida de 8 horas
DECLARE @Ok BIT;
BEGIN TRANSACTION;
EXEC #preparar;
INSERT dbo.TrabajadorTurno (TrabajadorId, Fecha, TurnoId) VALUES
    (1, '2026-09-15', 1);
INSERT dbo.Marcacion (TrabajadorId, FechaHora, Tipo, Origen) VALUES
    (1, '2026-09-15 08:00:00', 'E', 'TEST'),
    (1, '2026-09-16 00:30:00', 'S', 'TEST');
INSERT #Esperado VALUES
    (1, '12345678-5', N'Ana Prueba', N'Diurno', '2026-09-15 08:00:00', '2026-09-16 00:30:00', 16.50, 0, 'Completo');
EXEC #comparar N'17. Turno diurno: sale después de medianoche, con margen de salida de 8 horas', @Ok OUTPUT, @GraciaSalidaMin = 480;
ROLLBACK TRANSACTION;
INSERT #Resultado VALUES (N'17. Turno diurno: sale después de medianoche, con margen de salida de 8 horas', @Ok);
GO
-- 18. Trabajador inactivo no aparece
DECLARE @Ok BIT;
BEGIN TRANSACTION;
EXEC #preparar;
INSERT dbo.Trabajador (TrabajadorId, EmpresaId, Rut, Nombre, Activo) VALUES (3, 1, '15678234-3', N'Carla Inactiva', 0);
INSERT dbo.TrabajadorTurno (TrabajadorId, Fecha, TurnoId) VALUES
    (1, '2026-09-15', 1), (3, '2026-09-15', 1);
INSERT dbo.Marcacion (TrabajadorId, FechaHora, Tipo, Origen) VALUES
    (1, '2026-09-15 08:00:00', 'E', 'TEST'),
    (1, '2026-09-15 17:00:00', 'S', 'TEST'),
    (3, '2026-09-15 08:00:00', 'E', 'TEST');
INSERT #Esperado VALUES
    (1, '12345678-5', N'Ana Prueba', N'Diurno', '2026-09-15 08:00:00', '2026-09-15 17:00:00', 9.00, 0, 'Completo');
EXEC #comparar N'18. Trabajador inactivo no aparece', @Ok OUTPUT;
ROLLBACK TRANSACTION;
INSERT #Resultado VALUES (N'18. Trabajador inactivo no aparece', @Ok);
GO
-- 19. Trabajador de otra empresa no aparece
DECLARE @Ok BIT;
BEGIN TRANSACTION;
EXEC #preparar;
INSERT dbo.Empresa (EmpresaId, Nombre) VALUES (2, N'Otra Empresa');
INSERT dbo.Trabajador (TrabajadorId, EmpresaId, Rut, Nombre, Activo) VALUES (4, 2, '11223344-K', N'Diego Externo', 1);
INSERT dbo.TrabajadorTurno (TrabajadorId, Fecha, TurnoId) VALUES
    (1, '2026-09-15', 1), (4, '2026-09-15', 1);
INSERT dbo.Marcacion (TrabajadorId, FechaHora, Tipo, Origen) VALUES
    (1, '2026-09-15 08:00:00', 'E', 'TEST'),
    (1, '2026-09-15 17:00:00', 'S', 'TEST'),
    (4, '2026-09-15 08:00:00', 'E', 'TEST');
INSERT #Esperado VALUES
    (1, '12345678-5', N'Ana Prueba', N'Diurno', '2026-09-15 08:00:00', '2026-09-15 17:00:00', 9.00, 0, 'Completo');
EXEC #comparar N'19. Trabajador de otra empresa no aparece', @Ok OUTPUT;
ROLLBACK TRANSACTION;
INSERT #Resultado VALUES (N'19. Trabajador de otra empresa no aparece', @Ok);
GO
-- 20. Trabajador sin turno ese día no aparece
DECLARE @Ok BIT;
BEGIN TRANSACTION;
EXEC #preparar;
INSERT dbo.TrabajadorTurno (TrabajadorId, Fecha, TurnoId) VALUES
    (1, '2026-09-15', 1);
INSERT dbo.Marcacion (TrabajadorId, FechaHora, Tipo, Origen) VALUES
    (1, '2026-09-15 08:00:00', 'E', 'TEST'),
    (1, '2026-09-15 17:00:00', 'S', 'TEST'),
    (2, '2026-09-15 08:00:00', 'E', 'TEST');
INSERT #Esperado VALUES
    (1, '12345678-5', N'Ana Prueba', N'Diurno', '2026-09-15 08:00:00', '2026-09-15 17:00:00', 9.00, 0, 'Completo');
EXEC #comparar N'20. Trabajador sin turno ese día no aparece', @Ok OUTPUT;
ROLLBACK TRANSACTION;
INSERT #Resultado VALUES (N'20. Trabajador sin turno ese día no aparece', @Ok);
GO
-- 21. Varias marcaciones: primera entrada y última salida
DECLARE @Ok BIT;
BEGIN TRANSACTION;
EXEC #preparar;
INSERT dbo.TrabajadorTurno (TrabajadorId, Fecha, TurnoId) VALUES
    (1, '2026-09-15', 1);
INSERT dbo.Marcacion (TrabajadorId, FechaHora, Tipo, Origen) VALUES
    (1, '2026-09-15 08:00:00', 'E', 'TEST'),
    (1, '2026-09-15 08:00:40', 'E', 'TEST'),
    (1, '2026-09-15 16:00:00', 'S', 'TEST'),
    (1, '2026-09-15 17:00:00', 'S', 'TEST');
INSERT #Esperado VALUES
    (1, '12345678-5', N'Ana Prueba', N'Diurno', '2026-09-15 08:00:00', '2026-09-15 17:00:00', 9.00, 0, 'Completo');
EXEC #comparar N'21. Varias marcaciones: primera entrada y última salida', @Ok OUTPUT;
ROLLBACK TRANSACTION;
INSERT #Resultado VALUES (N'21. Varias marcaciones: primera entrada y última salida', @Ok);
GO
-- 22. Marcaciones justo en el límite del margen
DECLARE @Ok BIT;
BEGIN TRANSACTION;
EXEC #preparar;
INSERT dbo.TrabajadorTurno (TrabajadorId, Fecha, TurnoId) VALUES
    (1, '2026-09-15', 1);
INSERT dbo.Marcacion (TrabajadorId, FechaHora, Tipo, Origen) VALUES
    (1, '2026-09-15 07:00:00', 'E', 'TEST'),
    (1, '2026-09-15 18:00:00', 'S', 'TEST');
INSERT #Esperado VALUES
    (1, '12345678-5', N'Ana Prueba', N'Diurno', '2026-09-15 07:00:00', '2026-09-15 18:00:00', 11.00, 0, 'Completo');
EXEC #comparar N'22. Marcaciones justo en el límite del margen', @Ok OUTPUT;
ROLLBACK TRANSACTION;
INSERT #Resultado VALUES (N'22. Marcaciones justo en el límite del margen', @Ok);
GO
-- 23. Margen de entrada de 2 horas
DECLARE @Ok BIT;
BEGIN TRANSACTION;
EXEC #preparar;
INSERT dbo.TrabajadorTurno (TrabajadorId, Fecha, TurnoId) VALUES
    (1, '2026-09-15', 1);
INSERT dbo.Marcacion (TrabajadorId, FechaHora, Tipo, Origen) VALUES
    (1, '2026-09-15 06:30:00', 'E', 'TEST'),
    (1, '2026-09-15 17:00:00', 'S', 'TEST');
INSERT #Esperado VALUES
    (1, '12345678-5', N'Ana Prueba', N'Diurno', '2026-09-15 06:30:00', '2026-09-15 17:00:00', 10.50, 0, 'Completo');
EXEC #comparar N'23. Margen de entrada de 2 horas', @Ok OUTPUT, @GraciaEntradaMin = 120;
ROLLBACK TRANSACTION;
INSERT #Resultado VALUES (N'23. Margen de entrada de 2 horas', @Ok);
GO
SELECT CASE Ok WHEN 1 THEN 'OK' ELSE 'FALLA' END AS Resultado, Prueba FROM #Resultado ORDER BY Prueba;

IF EXISTS (SELECT 1 FROM #Resultado WHERE Ok = 0)
    RAISERROR(N'Hay pruebas que fallan.', 16, 1);
GO
