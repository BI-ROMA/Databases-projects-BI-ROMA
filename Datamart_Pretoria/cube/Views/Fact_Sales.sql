/*==================================================================================================
  cube.Fact_Sales: vista del cubo tabular de Pretoria
  Muestra: Las lineas de venta (comprobantes validos): llaves de las dimensiones y medidas. Sin
           Period (sale de DimDates), Item, Pieces, IGVPercent ni fechas de carga.
           IdSalesForce = mes + cartera de la linea (misma formula que cube.DimSalesForce): jefe,
           supervisor, vendedor y cartera salen de la foto del mes. El equipo va dentro de
           cube.DimTeams: sin IdTeamGroup (la tabla si lo guarda). El ubigeo va dentro de
           cube.DimCustomers: sin IdUbigeo (la tabla si lo guarda).
           La unidad sale de cube.DimProducts: sin IdUnit ni UnitQuantity (la tabla guarda la
           unidad de la linea). UnitMinQuantity = piezas (Quantity); UnitMaxQuantity = piezas /
           piezas del producto (cajas o paquetes equivalentes).
           Los montos terminan en ExIGV (sin IGV) o IncIGV (con IGV).
           PriceBefDiscExIGV = precio de lista por pieza, antes de descuentos.
  Lee de : dbo.Fact_Sales, dbo.DimProducts
  Llave  : una fila por linea de comprobante
==================================================================================================*/
CREATE VIEW [cube].[Fact_Sales]
AS
SELECT
    f.DateKey,
    CONVERT(bigint, f.DateKey / 100 * 100 + 1) * 100000 + f.IdPortfolio AS IdSalesForce,
    f.IdTeam,
    f.IdTerritory,
    f.IdChannel,
    f.IdSupplier,
    f.IdClassification,
    f.IdProduct,
    f.IdPromotion,
    f.IdCustomer,
    f.IdSaleType,
    f.IdDocument,
    f.IdWarehouse,
    f.IsBonus,
    f.IsPromotion,
    CONVERT(numeric(19, 6), f.Quantity / NULLIF(p.Pieces, 0)) AS UnitMaxQuantity,
    f.Quantity AS UnitMinQuantity,
    f.DiscountPercentP,
    f.DiscountPExIGV,
    f.DiscountPIncIGV,
    f.DiscountPercentF,
    f.DiscountFExIGV,
    f.DiscountFIncIGV,
    f.PriceBefDiscExIGV,
    f.TotalSaleExIGV,
    f.TotalSaleIncIGV,
    f.Cost,
    f.TotalCostExIGV,
    f.TotalCostIncIGV,
    f.[Weight]
FROM dbo.Fact_Sales f
LEFT JOIN dbo.DimProducts p
    ON p.IdProduct = f.IdProduct;
GO
