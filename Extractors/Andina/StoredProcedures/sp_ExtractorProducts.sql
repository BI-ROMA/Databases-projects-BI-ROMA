CREATE procedure [Andina].[sp_ExtractorProducts]

AS


BEGIN


	drop table if exists #ExtractorProducts

	;with dt as(
		
		select distinct CodigoDistribuidor, CodigoProducto from [Andina].[ExtractorSales]
		union
		select distinct CodigoDistribuidor, CodigoProducto from [Andina].[ExtractorStock]
		
	)
	select 
		a.CodigoDistribuidor,
		[Familia] = c.CategoryName,
		[SubFamilia] = c.CategoryJES,
		a.CodigoProducto,
		[NombreProducto] = b.ProductName,
		[CodigoMarca] = CASE WHEN  b.Name_Brand is null THEN '' ELSE b.Name_Brand END
	into #ExtractorProducts
	from dt a
	left join [BI].[Datamart_Roma].[dbo].[Dimproducts] b on a.CodigoProducto = b.ProductCode
	left join [BI].[Datamart_Roma].[dbo].[DimCategories] c on b.IdCategory = c.IdCategory
	


	delete from [Andina].[ExtractorProducts]


	insert into [Andina].[ExtractorProducts]
	select * from #ExtractorProducts


END

GO

