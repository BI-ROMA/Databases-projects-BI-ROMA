CREATE procedure [Molitalia].[sp_Extractor_Stock] as 


begin

	drop table if exists #ExtractorStock

	select 
		[WarehouseCode] = c.WarehouseCode,
		[ProductCode] = d.ProductCode,
		[Date] = replace(convert(varchar, b.Date, 103), '-', '/'),
		[Quantity] = a.UnitMinStock,
		[ValuedStock] = a.UnitMinValuedStock	
	into #ExtractorStock
	from BI.Datamart_Roma.dbo.Fact_Stock a
	inner join BI.Datamart_Roma.dbo.DimDates b on a.DateKey = b.DateKey
    inner join BI.Datamart_Roma.dbo.DimWarehouses c on a.IdWarehouse = c.IdWarehouse
    inner join BI.Datamart_Roma.dbo.DimProducts d on a.IdProduct = d.IdProduct	
    where a.DateKey = convert(varchar(8), getdate() -1, 112) and c.IdWarehouse in (2,3) and a.IdSupplier = 6 and a.UnitMinStock > 0


	delete from Molitalia.Extractor_Stock


    insert into Molitalia.Extractor_Stock
    select * from #ExtractorStock


end

GO

