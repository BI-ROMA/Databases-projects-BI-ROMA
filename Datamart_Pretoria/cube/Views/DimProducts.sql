/*==================================================================================================
  cube.DimProducts: vista del cubo tabular de Pretoria
  Muestra: Los productos, con su marca y sus unidades de venta (maxima) y de pieza (minima).
  Lee de : dbo.DimProducts, dbo.DimBrands, dbo.DimUnits (dos veces)
  Llave  : IdProduct
  Reglas : conserva la fila 0 ('SIN ...'), porque los hechos apuntan a ella. Sin fechas de carga.
           La unidad no tiene vista propia: va aqui (cube.DimUnits no existe); los hechos del cubo
           no llevan IdUnit.
==================================================================================================*/
CREATE VIEW [cube].[DimProducts]
AS
SELECT
    p.IdProduct,
    p.ProductCode,
    p.ProductName,
    p.ProductCodeX,
    b.BrandCode,
    b.BrandName,
    ux.UnitCode AS UnitMaxCode,
    ux.UnitName AS UnitMaxName,
    p.Pieces,
    un.UnitCode AS UnitMinCode,
    un.UnitName AS UnitMinName,
    p.[Weight],
    p.Promotion,
    p.IsActive
FROM dbo.DimProducts p
LEFT JOIN dbo.DimBrands b
    ON b.IdBrand = p.IdBrand
LEFT JOIN dbo.DimUnits ux
    ON ux.IdUnit = p.IdUnitMax
LEFT JOIN dbo.DimUnits un
    ON un.IdUnit = p.IdUnitMin;
GO
