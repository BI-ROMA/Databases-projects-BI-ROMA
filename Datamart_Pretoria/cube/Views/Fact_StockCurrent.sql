/*==================================================================================================
  cube.Fact_StockCurrent: vista del cubo tabular de Pretoria
  Muestra: El stock actual: la ultima foto cargada de Fact_Stock.
  Lee de : dbo.Fact_Stock, dbo.DimBranches
  Llave  : una fila por almacen y producto de la ultima foto
  Reglas : solo almacenes principales (los de DimBranches.IdWarehouse), como cube.DimWarehouses.
           La tabla Fact_Stock guarda todos los almacenes.
           La unidad y las piezas por unidad salen de cube.DimProducts: sin IdUnit ni Pieces (la
           tabla los guarda). UnitMax* esta en cajas o paquetes y UnitMin* en piezas.
==================================================================================================*/
CREATE VIEW [cube].[Fact_StockCurrent]
AS
SELECT
    f.DateKey,
    f.IdWarehouse,
    f.IdProduct,
    f.IdClassification,
    f.IdSupplier,
    f.UnitMaxCost,
    f.UnitMaxStock,
    f.UnitMaxValuedStock,
    f.UnitMaxCommitted,
    f.UnitMaxAvailable,
    f.UnitMinCost,
    f.UnitMinStock,
    f.UnitMinValuedStock,
    f.UnitMinCommitted,
    f.UnitMinAvailable,
    f.[Weight]
FROM dbo.Fact_Stock f
WHERE f.DateKey = (SELECT MAX(x.DateKey) FROM dbo.Fact_Stock x)
  AND EXISTS (SELECT 1 FROM dbo.DimBranches b WHERE b.IdWarehouse = f.IdWarehouse);
GO
