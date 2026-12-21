/*==================================================================================================
  cube.DimTeams: vista del cubo tabular de Pretoria
  Muestra: Las mesas. Su territorio y su sede van en cube.DimTerritories.
  Lee de : dbo.DimTeams
  Llave  : IdTeam
  Reglas : conserva la fila 0 ('SIN ...'), porque los hechos apuntan a ella. Sin fechas de carga.
==================================================================================================*/
CREATE VIEW [cube].[DimTeams]
AS
SELECT
    t.IdTeam,
    t.TeamCode,
    t.TeamName,
    t.IsActive
FROM dbo.DimTeams t;
GO
