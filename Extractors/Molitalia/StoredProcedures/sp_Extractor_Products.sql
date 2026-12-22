CREATE procedure [Molitalia].[sp_Extractor_Products] as 


begin

	drop table if exists #Extractor_Products


	;with dt as (

		select distinct WarehouseCode, ProductCode
		from Molitalia.Extractor_Sales
		union all
		select distinct WarehouseCode, ProductCode
		from Molitalia.Extractor_Stock

	)
	select 
		distinct
		[WarehouseCode] = a.WarehouseCode,
		[ProductCode] = b.ProductCode,
		[ProductName] = b.ProductName,
		[UnitMin] = 'PZA',
		CASE WHEN SUBSTRING(a.ProductCode, 4, 1) = 'P' THEN 2 ELSE 1 END AS ProductType
	into #Extractor_Products
	from dt a
	inner join BI.Datamart_Roma.dbo.DimProducts b on a.ProductCode = b.ProductCode



	delete from Molitalia.Extractor_Products


	insert into Molitalia.Extractor_Products
	select * from #Extractor_Products


end

GO

