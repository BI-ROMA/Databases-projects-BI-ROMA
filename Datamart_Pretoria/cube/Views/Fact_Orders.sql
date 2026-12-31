/*==================================================================================================
  cube.Fact_Orders: vista del cubo tabular de Pretoria
  Muestra: Las lineas de pedido: llaves de las dimensiones y medidas. Sin Period (sale de
           DimDates), Item, IdUnit, Pieces, TaxPercent, PromotionList ni fechas de carga.
           IdSalesForce = mes + cartera de la linea (misma formula que cube.DimSalesForce): jefe,
           supervisor, vendedor y cartera salen de la foto del mes. El equipo va dentro de
           cube.DimTeams: sin IdTeamGroup (la tabla si lo guarda). El ubigeo va dentro de
           cube.DimCustomers: sin IdUbigeo (la tabla si lo guarda).
           UnitMaxQuantity = cajas o paquetes y UnitMinQuantity = piezas; UnitMaxNoStock y
           UnitMinNoStock, lo mismo de lo que no se atendio por falta de stock.
           UnitMaxPrice* = precio por caja o paquete y UnitMinPrice* = por pieza: el de lista, antes de
           descuentos, sin y con el IGV de la linea (lo exonerado tiene el mismo precio en los dos).
  Lee de : dbo.Fact_Orders
  Llave  : una fila por linea de pedido
  Reglas : la linea que Goal quito por falta de stock tiene cantidad y venta 0: para contar lo
           pedido de verdad (cobertura), filtrar UnitMinQuantity distinta de 0.
           El precio no se suma: el promedio es la suma de precio x cantidad entre la suma de cantidad,
           sin bonificaciones, que traen precio 0. En lo vendido suelto, el precio por caja es el de la
           pieza x las piezas de la caja.
==================================================================================================*/
CREATE VIEW [cube].[Fact_Orders]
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
    f.IdOrder,
    f.IdWarehouse,
    f.IsBonus,
    f.IsPromotion,
    f.UnitMaxQuantity,
    f.UnitMinQuantity,
    f.UnitMaxPriceWithoutIGV,
    f.UnitMaxPriceWithIGV,
    f.UnitMinPriceWithoutIGV,
    f.UnitMinPriceWithIGV,
    f.TotalSaleWithoutIGV,
    f.TaxAmount,
    f.TotalSaleWithIGV,
    f.Cost,
    f.TotalCostWithoutIGV,
    f.TotalCostWithIGV,
    f.[Weight],
    f.UnitMaxNoStock,
    f.UnitMinNoStock,
    f.NoStockWithoutIGV,
    f.NoStockWithIGV,
    f.DiscountPercentP,
    f.DiscountPWithoutIGV,
    f.DiscountPWithIGV,
    f.PromotionPercent,
    f.PromotionDiscountWithoutIGV,
    f.PromotionDiscountWithIGV,
    f.DiscountPercentF,
    f.DiscountFWithoutIGV,
    f.DiscountFWithIGV
FROM dbo.Fact_Orders f;
GO
