CREATE procedure [Andina].[sp_ExtractorSellers]
AS

BEGIN



	drop table if exists #ExtractorSellers



	select distinct
		a.CodigoDistribuidor,
		a.CodigoVendedor,
		[NombreVendedor] = b.SellerName,
		[UnidadNegocio] = c.ChannelName,
		[Activo] = case b.Active when 'A' then '1' else '0' end
	into #ExtractorSellers
	from [Andina].[ExtractorSales] a
	left join [BI].[Datamart_Roma].[dbo].[DimSellers] b on a.CodigoVendedor = b.SellerCode
	left join [BI].[Datamart_Roma].[dbo].[DimChannels] c on b.IdChannel = c.IdChannel



	delete from [Andina].[ExtractorSellers]



	insert into [Andina].[ExtractorSellers]
	select * from #ExtractorSellers



END

GO

