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
           Los montos terminan en ExIGV (sin IGV) o IncIGV (con IGV).
           PriceBefDiscExIGV y PriceBefDiscIncIGV = precio de lista por pieza, antes de descuentos, sin
           y con el IGV de la linea (lo exonerado tiene el mismo en los dos).
  Lee de : dbo.Fact_Orders
  Llave  : una fila por linea de pedido
  Reglas : la linea que Goal quito por falta de stock tiene cantidad y venta 0: para contar lo
           pedido de verdad (cobertura), filtrar UnitMinQuantity distinta de 0.
           El precio no se suma. Promedio = suma de precio x UnitMinQuantity, sin bonificaciones (traen
           precio 0), entre la suma de UnitMinQuantity (por pieza) o de UnitMaxQuantity (por caja).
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
    f.PriceBefDiscExIGV,
    f.PriceBefDiscIncIGV,
    f.TotalSaleExIGV,
    f.TaxAmount,
    f.TotalSaleIncIGV,
    f.Cost,
    f.TotalCostExIGV,
    f.TotalCostIncIGV,
    f.[Weight],
    f.UnitMaxNoStock,
    f.UnitMinNoStock,
    f.NoStockExIGV,
    f.NoStockIncIGV,
    f.DiscountPercentP,
    f.DiscountPExIGV,
    f.DiscountPIncIGV,
    f.PromotionPercent,
    f.PromotionDiscountExIGV,
    f.PromotionDiscountIncIGV,
    f.DiscountPercentF,
    f.DiscountFExIGV,
    f.DiscountFIncIGV
FROM dbo.Fact_Orders f;
GO
