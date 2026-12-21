/*==================================================================================================
  cube.DimTeamGroups: vista del cubo tabular de Pretoria
  Muestra: Los equipos de venta (FERRATA, ITALICA, ...).
  Lee de : dbo.DimTeamGroups
  Llave  : IdTeamGroup
  Reglas : conserva la fila 0 ('SIN ...'), porque los hechos apuntan a ella. Sin fechas de carga.
==================================================================================================*/
CREATE VIEW [cube].[DimTeamGroups]
AS
SELECT
    g.IdTeamGroup,
    g.TeamGroupCode,
    g.TeamGroupName,
    g.IsActive
FROM dbo.DimTeamGroups g;
GO
