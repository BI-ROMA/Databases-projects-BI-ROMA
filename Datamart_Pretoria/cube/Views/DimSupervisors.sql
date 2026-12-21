/*==================================================================================================
  cube.DimSupervisors: vista del cubo tabular de Pretoria
  Muestra: Los supervisores.
  Lee de : dbo.DimSupervisors
  Llave  : IdSupervisor
  Reglas : conserva la fila 0 ('SIN ...'), porque los hechos apuntan a ella. Sin fechas de carga.
==================================================================================================*/
CREATE VIEW [cube].[DimSupervisors]
AS
SELECT
    s.IdSupervisor,
    s.SupervisorCode,
    s.SupervisorName,
    s.SupervisorNameShort,
    s.IsActive
FROM dbo.DimSupervisors s;
GO
