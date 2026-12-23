/*==================================================================================================
  cube.DimTerritories: vista del cubo tabular de Pretoria
  Muestra: Las zonas y sus sedes (los territorios de venta). Jerarquia: zona > sede, p. ej.
           JAEN > JAEN y JAEN PROVINCIAS. ZoneCode = codigo de la sede de Goal (DimBranches);
           ZoneName, TerritoryName y TerritoryNameShort se corrigen a mano en dbo.DimTerritories.
           Sin ubigeo: el ubigeo va en cube.DimCustomers.
  Lee de : dbo.DimTerritories, dbo.DimBranches
  Llave  : IdTerritory
  Reglas : conserva la fila 0 ('SIN ...'), porque los hechos apuntan a ella. Sin fechas de carga.
==================================================================================================*/
CREATE VIEW [cube].[DimTerritories]
AS
SELECT
    t.IdTerritory,
    b.BranchCode AS ZoneCode,
    t.ZoneName,
    t.TerritoryCode,
    t.TerritoryName,
    t.TerritoryNameShort,
    t.IsActive
FROM dbo.DimTerritories t
LEFT JOIN dbo.DimBranches b
    ON b.IdBranch = t.IdBranch;
GO
