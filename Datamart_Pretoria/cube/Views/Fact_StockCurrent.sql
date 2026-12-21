/*==================================================================================================
  cube.Fact_StockCurrent: vista del cubo tabular de Pretoria
  Muestra: El stock actual: la ultima foto cargada de Fact_Stock.
  Lee de : dbo.Fact_Stock
  Llave  : una fila por almacen y producto de la ultima foto
==================================================================================================*/
CREATE VIEW [cube].[Fact_StockCurrent]
AS
SELECT
    f.DateKey,
    f.IdWarehouse,
    f.IdProduct,
    f.IdClassification,
    f.IdSupplier,
    f.IdUnit,
    f.Pieces,
    f.UnitMaxCost,
    f.UnitMaxStock,
    f.UnitMaxValuedStock,
    f.UnitMaxCommitted,
    f.UnitMinCost,
    f.UnitMinStock,
    f.UnitMinValuedStock,
    f.UnitMinCommitted,
    f.[Weight]
FROM dbo.Fact_Stock f
WHERE f.DateKey = (SELECT MAX(x.DateKey) FROM dbo.Fact_Stock x);
GO
