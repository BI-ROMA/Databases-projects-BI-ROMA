/*==================================================================================================
  cube.Fact_StockEndOfMonth: vista del cubo tabular de Pretoria
  Muestra: El stock de cierre de cada mes: la ultima foto cargada de cada mes. El mes en curso
           muestra su ultima foto hasta que cierra (Roma usa el ultimo dia exacto del mes).
  Lee de : dbo.Fact_Stock, dbo.DimWarehouses
  Llave  : una fila por mes, almacen y producto
  Reglas : solo almacenes principales (DimWarehouses.IsMain = 'Y'), como cube.DimWarehouses.
           La tabla Fact_Stock guarda todos los almacenes.
           La unidad y las piezas por unidad salen de cube.DimProducts: sin IdUnit ni Pieces (la
           tabla los guarda). UnitMax* esta en cajas o paquetes y UnitMin* en piezas.
==================================================================================================*/
CREATE VIEW [cube].[Fact_StockEndOfMonth]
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
WHERE f.DateKey IN (SELECT MAX(x.DateKey) FROM dbo.Fact_Stock x GROUP BY x.DateKey / 100)
  AND EXISTS (SELECT 1 FROM dbo.DimWarehouses w WHERE w.IdWarehouse = f.IdWarehouse AND w.IsMain = 'Y');
GO
