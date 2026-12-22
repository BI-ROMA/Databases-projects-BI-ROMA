
CREATE PROCEDURE [Clorox].[sp_ExtractorSales]
AS
BEGIN
    
    drop table if exists #ExtractorSales
  
    select
        CodigoDistribuidor = CONVERT(VARCHAR, case a.IdWarehouse when 3 then '14001197' when 2 then '14001985' when 1 then '14006574' end),
        ventasID = CONVERT(VARCHAR, b.DocEntry),
        NroFactura = CONVERT(VARCHAR, CONCAT(b.DocumentType, b.Series, b.Number)),
        Fecha = CONVERT(VARCHAR, d.Date),
        CodigoCliente = CONVERT(VARCHAR, e.CustomerCodeX),
        NumeroItem = CONVERT(VARCHAR, a.Item),
        CodigoProducto = CONVERT(VARCHAR, f.ProductCode),
        Cantidad = CONVERT(VARCHAR, convert(decimal(18,4), a.Quantity)),
        VentaSinIGV = CONVERT(VARCHAR, convert(decimal(18,4), a.TotalSaleWithoutIGV)),
        VentaConIGV = CONVERT(VARCHAR, convert(decimal(18,4), a.TotalSaleWithIGV)),
        Descuento = CONVERT(VARCHAR, convert(decimal(18,4), 0)),
        IndicCombo = CONVERT(VARCHAR, case a.IsBonus when 1 then 'B' else 'P' end),
        CodCombo = CONVERT(VARCHAR, ''),
        CodigoPromocion = CONVERT(VARCHAR, case h.PromotionCode when 0 then '' else h.PromotionCode end),
        CodigoVendedor = CONVERT(VARCHAR, g.SellerCode),
        
        CantidadDevuelta = CONVERT(VARCHAR, convert(decimal(18,4), 0)),
        BonificacionSoles = CONVERT(VARCHAR, convert(decimal(18,4),  case a.IsBonus when 1 then a.PriceBeforeDiscount*a.Quantity else 0 end)),
        BonificacionUnidades = CONVERT(VARCHAR, convert(decimal(18,4), case a.IsBonus when 1 then a.Quantity else 0 end)),

        Periodo = CONVERT(VARCHAR, MONTH(d.Date))
    into #ExtractorSales
    from BI.Datamart_Roma.dbo.Fact_Sales a
    inner join BI.Datamart_Roma.dbo.DimDocuments b on a.IdDocument = b.IdDocument
    inner join BI.Datamart_Roma.dbo.DimDates d on a.DateKey = d.DateKey
    inner join BI.Datamart_Roma.dbo.DimCustomers e on a.IdCustomer = e.IdCustomer
    inner join BI.Datamart_Roma.dbo.DimProducts f on a.IdProduct = f.IdProduct
    inner join BI.datamart_roma.dbo.DimSellers g on a.IdSeller = g.IdSeller
    inner join BI.datamart_roma.dbo.DimPromotions h on a.IdPromotion = h.IdPromotion
    where a.IdSaleType = 2 and a.IdSupplier = 1 and a.IdWarehouse in (1,2,3) and a.DateKey >= convert(varchar, DATEADD(MONTH, DATEDIFF(MONTH, 0, GETDATE()) - 2, 0), 112) 



    delete from Clorox.ExtractorSales

    insert into Clorox.ExtractorSales
    select * from #ExtractorSales

   



END

GO

