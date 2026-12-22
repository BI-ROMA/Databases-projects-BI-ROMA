CREATE procedure [Ajinomoto].[sp_ExtractorSales]

as

BEGIN

	drop table if exists #ExtractorSales;

	SELECT 
		CodigoDistribuidor = CONVERT(NVARCHAR, case a.IdWarehouse when 3 then '1000059021' else '1700000327' end),
		ventasID = CONVERT(VARCHAR, b.DocEntry),
		NroFactura = CONVERT(VARCHAR, CONCAT(b.DocumentType, b.Series, b.Number)),
		Fecha = CONVERT(VARCHAR, c.Date),
		CodigoCliente = CONVERT(VARCHAR, e.CustomerCodeX),
		NumeroItem = CONVERT(VARCHAR, a.Item),
		CodigoProducto = CONVERT(VARCHAR, f.ProductCode),
		Cantidad = CONVERT(VARCHAR, convert(decimal(18,0), a.Quantity)),
        VentaSinIGV = CONVERT(VARCHAR, convert(decimal(18,4), a.TotalSaleWithoutIGV)),
        VentaConIGV = CONVERT(VARCHAR, convert(decimal(18,4), a.TotalSaleWithIGV)),
        PrecioPorCaja = CONVERT(VARCHAR, convert(decimal(18,4), 0)),
		Descuento = CONVERT(VARCHAR, convert(decimal(18,4), 0)),
		IndicCombo = CONVERT(VARCHAR, case a.IsBonus when 1 then 'B' else 'P' end),
        CodCombo = CONVERT(VARCHAR, ''),
        CodigoPromocion = CONVERT(VARCHAR, case h.PromotionCode when 0 then '' else h.PromotionCode end),
        CodigoVendedor = CONVERT(VARCHAR, g.SellerCode),
		CantidadDevuelta = CONVERT(VARCHAR, convert(decimal(18,4), 0)),
        BonificacionSoles = CONVERT(VARCHAR, convert(decimal(18,4),  case a.IsBonus when 1 then a.PriceBeforeDiscount*a.Quantity else 0 end)),
        BonificacionUnidades = CONVERT(VARCHAR, convert(decimal(18,4), case a.IsBonus when 1 then a.Quantity else 0 end)),
        Periodo = CONVERT(VARCHAR, MONTH(c.Date))
	into #ExtractorSales
	FROM BI.Datamart_Roma.dbo.Fact_Sales a
	inner join BI.Datamart_Roma.dbo.DimDocuments b on a.IdDocument = b.IdDocument
	inner join BI.Datamart_Roma.dbo.DimDates c on a.DateKey = c.DateKey
	inner join BI.Datamart_Roma.dbo.DimCustomers e on a.IdCustomer = e.IdCustomer
	inner join BI.Datamart_Roma.dbo.DimProducts f on a.IdProduct = f.IdProduct
	inner join BI.datamart_roma.dbo.DimSellers g on a.IdSeller = g.IdSeller
	inner join BI.datamart_roma.dbo.DimPromotions h on a.IdPromotion = h.IdPromotion
	WHERE a.IdSupplier = 21 and a.IdSaleType = 2 and a.IdWarehouse in (2,3) and a.DateKey >= convert(varchar, DATEADD(MONTH, DATEDIFF(MONTH, 0, GETDATE()) - 2, 0), 112) 



	delete from Ajinomoto.ExtractorSales

    insert into Ajinomoto.ExtractorSales
    select * from #ExtractorSales



END

GO

