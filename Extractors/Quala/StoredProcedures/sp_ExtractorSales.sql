CREATE procedure [Quala].[sp_ExtractorSales]

as

BEGIN

    drop table if exists #ExtractorSales

	select 
		concat(g.Series,g.Number) NumberInvoice, 
		c.ProductCode, 
		c.ProductName,
		'PZA' Unit, 
		a.TotalSaleWithoutIGV, 
		a.Quantity,        
		case a.IsBonus when 1 then 'BO' else '' end IsBonus,
		d.SellerCode, 
		d.SellerName,
        
		e.SupervisorCode,
		e.SupervisorName,        
		f.CustomerCode,
		convert(varchar, b.Date, 103) Date, 
        case h.IdWarehouse when 1 then '03' when 2 then '02' when 3 then '01' when 6 then '04' else '99' end CompanyCode, 
        b.MonthKey Period
        
	into #ExtractorSales
	from BI.Datamart_Roma.dbo.Fact_Sales a
	inner join BI.Datamart_Roma.dbo.DimDates b on a.Datekey = b.Datekey
	inner join BI.Datamart_Roma.dbo.DimProducts c on a.IdProduct = c.IdProduct
	inner join BI.Datamart_Roma.dbo.DimSellers d on a.IdSeller = d.IdSeller
	inner join BI.Datamart_Roma.dbo.DimSupervisors e on a.IdSupervisor = e.IdSupervisor
	inner join BI.Datamart_Roma.dbo.DimCustomers f on a.IdCustomer = f.IdCustomer
	inner join BI.Datamart_Roma.dbo.DimDocuments g on a.IdDocument = g.IdDocument
	inner join BI.Datamart_Roma.dbo.DimWarehouses h on a.IdWarehouse = h.IdWarehouse
	where a.Period >= CONVERT(VARCHAR(6), DATEADD(MONTH, -1, GETDATE()), 112) and a.IdWarehouse in (1,2,3,6) and a.IdSupplier = 31





    
	update #ExtractorSales 
		set 
			ProductCode = CONCAT(ProductCode,IsBonus), 
			ProductName = CONCAT(ProductName,IsBonus) 
	where isbonus = 'BO'




    delete from [Quala].[ExtractorSales]

	insert into [Quala].[ExtractorSales]
	select 
		NumberInvoice, ProductCode, ProductName, Unit, TotalSaleWithoutIGV,
		Quantity, SellerCode, SellerName, SupervisorCode, 
		SupervisorName, CustomerCode, Date, CompanyCode, Period
    --select *
	from #ExtractorSales



END

GO

