CREATE procedure [Andina].[sp_ExtractorStock]
as

begin



	drop table if exists #ExtractorStock



	select 
		[CodigoDistribuidor] =  case a.IdWarehouse 
									when 3 then 'E5044'
									when 2 then 'E5043'
									when 1 then 'E5045'
									when 8 then 'E5391'
									else 'NO DEFINIDO'	
								end,
		[CodigoProducto] = b.ProductCode,
		[ProductoUnidad] = a.Unit,
		[StockUnidades] = a.UnitMinStock,
		[StockValorizado] = a.UnitMinValuedStock,
		[Fecha] = FORMAT(CONVERT(DATE, CAST(a.Datekey AS VARCHAR(8)), 112), 'dd/MM/yyyy')
	into #ExtractorStock
	from [BI].[Datamart_Roma].dbo.[Fact_Stock] a
	inner join [BI].[Datamart_Roma].dbo.DimProducts b on a.IdProduct = b.IdProduct
	inner join [BI].[Datamart_Roma].dbo.DimWarehouses c on a.IdWarehouse = c.IdWarehouse
	where a.Datekey = convert(varchar, getdate() -1, 112) and a.IdSupplier = 94 and a.idWarehouse in (1,2,3,8)



	delete from [Andina].[ExtractorStock]


	insert into [Andina].[ExtractorStock]
	select * from #ExtractorStock



end

GO

