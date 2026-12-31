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
           Los montos terminan en ExIGV (sin IGV) o IncIGV (con IGV), y su impuesto va aparte, en Tax +
           el nombre: TotalSaleExIGV + TaxTotalSale = TotalSaleIncIGV. En lo exonerado el impuesto es 0.
           Price = precio de lista, antes de descuentos, y Cost = costo. Los dos son por pieza, igual que
           TaxPrice y TaxCost; TotalSale y TotalCost, con su impuesto, son de toda la linea.
           DiscountP = todo el descuento de la linea; en la bonificacion, el valor de lo regalado (100 %).
           IsPromotion es el padre: la bonificacion lleva las dos marcas. Bonificacion = IsBonus 1;
           promocion = IsPromotion 1 e IsBonus 0.
           DiscountF = descuento financiero: en 0 hasta definir como se aplica.
  Lee de : dbo.Fact_Orders
  Llave  : una fila por linea de pedido
  Reglas : la linea que Goal quito por falta de stock tiene cantidad y venta 0: para contar lo
           pedido de verdad (cobertura), filtrar UnitMinQuantity distinta de 0.
           Lo que es por pieza (Price, Cost, TaxPrice y TaxCost) no se suma. Precio promedio = suma de
           precio x UnitMinQuantity entre la suma de UnitMinQuantity (por pieza) o de UnitMaxQuantity
           (por caja), las dos sin bonificaciones (IsBonus = 1: su precio es calculado).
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
    f.PriceExIGV,
    f.PriceIncIGV,
    f.TotalSaleExIGV,
    f.TotalSaleIncIGV,
    f.CostExIGV,
    f.CostIncIGV,
    f.TotalCostExIGV,
    f.TotalCostIncIGV,
    f.TaxPrice,
    f.TaxTotalSale,
    f.TaxCost,
    f.TaxTotalCost,
    f.[Weight],
    f.UnitMaxNoStock,
    f.UnitMinNoStock,
    f.NoStockExIGV,
    f.NoStockIncIGV,
    f.DiscountPercentP,
    f.DiscountPExIGV,
    f.DiscountPIncIGV,
    f.DiscountPercentF,
    f.DiscountFExIGV,
    f.DiscountFIncIGV
FROM dbo.Fact_Orders f;
GO
