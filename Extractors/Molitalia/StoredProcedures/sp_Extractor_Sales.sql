CREATE procedure [Molitalia].[sp_Extractor_Sales] as 


begin


	drop table if exists #ExtractorSales;

	select
		[WarehouseCode] = k.WarehouseCode,
		[CustomerCode] = b.CustomerCode,
		[Date] = replace(convert(varchar, c.Date, 103), '-', '/'),
		[SellerCode] = d.SellerCode,
		[SupervisorCode] = e.SupervisorCode,
		[ProductCode] = f.ProductCode,
		[Quantity] = convert(int, a.Quantity),
		[TotalSaleWithoutIGV] = convert(decimal(18,2), a.TotalSaleWithoutIGV),
		[TeamCode] = g.TeamCode,
		[RouteCode] = '',--h.RouteCode,
		[IdSaleType] = a.IdSaleType,
		[DocumentType] = case i.TypeSale when 'D' then '07' else '01' end,
		[DocumentNumber] = concat(left(i.Series,4), '-', i.Number),
		[IsBonus] = a.IsBonus,
		[PromotionCode] = j.PromotionCode,
		[ReturnReason] = '',
		[DiscountPWithoutIGV] = convert(decimal(18,2), a.DiscountPWithoutIGV),
		[TotalCostWithoutIGV] = convert(decimal(18,2), a.TotalCostWithoutIGV)
	into #ExtractorSales
	from BI.Datamart_Roma.dbo.Fact_Sales a
	inner join BI.Datamart_Roma.dbo.DimCustomers b on a.IdCustomer = b.IdCustomer
	inner join BI.Datamart_Roma.dbo.DimDates c on a.datekey = c.datekey
	inner join BI.Datamart_Roma.dbo.DimSellers d on a.IdSeller = d.IdSeller
	inner join BI.Datamart_Roma.dbo.DimSupervisors e on a.IdSupervisor = e.IdSupervisor
	inner join BI.Datamart_Roma.dbo.DimProducts f on a.IdProduct = f.IdProduct
	inner join BI.Datamart_Roma.dbo.DimTeams g on a.IdTeam = g.IdTeam
	--inner join BI.Datamart_Roma.dbo.DimRoutes h on b.IdRoute = h.IdRoute
	inner join BI.Datamart_Roma.dbo.DimDocuments i on a.IdDocument = i.IdDocument
	inner join BI.Datamart_Roma.dbo.DimPromotions j on a.IdPromotion = j.IdPromotion
	inner join BI.Datamart_Roma.dbo.DimWarehouses k on a.IdWarehouse = k.IdWarehouse
	where [period] = case when day(getdate()) < 3 then convert(char(6), getdate(), 112) -1 else convert(char(6), getdate(), 112) end and a.IdWarehouse in (1,2,3) and a.IdSupplier = 6 and IdSaleType = 2



	delete from Molitalia.Extractor_Sales

	insert into Molitalia.Extractor_Sales
	select * from #ExtractorSales


end

GO

