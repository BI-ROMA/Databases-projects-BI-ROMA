/*==================================================================================================
  cube.Fact_Sales: vista del cubo tabular de Pretoria
  Muestra: Las lineas de venta (comprobantes validos): llaves de las dimensiones y medidas. Sin
           Period (sale de DimDates), Item, Pieces, IGVPercent ni fechas de carga.
           IdSalesForce = mes + cartera de la linea (misma formula que cube.DimSalesForce): jefe,
           supervisor, vendedor y cartera salen de la foto del mes. El equipo va dentro de
           cube.DimTeams: sin IdTeamGroup (la tabla si lo guarda).
  Lee de : dbo.Fact_Sales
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
    f.IdUbigeo,
    f.IdSaleType,
    f.IdDocument,
    f.IdWarehouse,
    f.IdUnit,
    f.IsBonus,
    f.IsPromotion,
    f.UnitQuantity,
    f.Quantity,
    f.DiscountPercentP,
    f.DiscountPWithoutIGV,
    f.DiscountPWithIGV,
    f.DiscountPercentF,
    f.DiscountFWithoutIGV,
    f.DiscountFWithIGV,
    f.PriceBeforeDiscount,
    f.TotalSaleWithoutIGV,
    f.TotalSaleWithIGV,
    f.Cost,
    f.TotalCostWithoutIGV,
    f.TotalCostWithIGV,
    f.[Weight]
FROM dbo.Fact_Sales f;
GO
