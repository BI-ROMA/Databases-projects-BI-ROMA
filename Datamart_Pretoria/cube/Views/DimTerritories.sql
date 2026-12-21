/*==================================================================================================
  cube.DimTerritories: vista del cubo tabular de Pretoria
  Muestra: Los territorios de venta (sede centro y provincias), con su zona, region y sede.
  Lee de : dbo.DimTerritories, dbo.DimBranches
  Llave  : IdTerritory
  Reglas : conserva la fila 0 ('SIN ...'), porque los hechos apuntan a ella. Sin fechas de carga.
==================================================================================================*/
CREATE VIEW [cube].[DimTerritories]
AS
SELECT
    t.IdTerritory,
    t.TerritoryCode,
    t.TerritoryName,
    t.TerritoryNameShort,
    t.ZoneName,
    t.RegionName,
    b.BranchCode,
    b.BranchName,
    t.IsActive
FROM dbo.DimTerritories t
LEFT JOIN dbo.DimBranches b
    ON b.IdBranch = t.IdBranch;
GO
