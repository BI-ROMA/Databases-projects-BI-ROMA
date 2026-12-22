create procedure andina.sp_ExtractorVehicles

as

begin


	drop table if exists #ExtractorVehicles


	select distinct 
		a.CodigoDistribuidor , 
		[CodigoVehiculo] = c.License, 
		[NombreVehiculo] = concat(c.License, '-', d.DeliveryManagerName)
	into #ExtractorVehicles
	from [Andina].ExtractorSales a
	left join [BI].[Datamart_Roma].[dbo].[DimDocuments] b on a.NumeroDocumento = concat(b.Series, b.Number)
	left join [BI].[Datamart_Roma].[dbo].[DimDeliverySheet] c on b.IdDeliverySheet = c.IdDeliverySheet
	left join [BI].[Datamart_Roma].[dbo].[DimDeliveryManager] d on c.IdDeliveryManager = d.IdDeliveryManager



	delete from Andina.ExtractorVehicles
	

	insert into Andina.ExtractorVehicles
	select * from #ExtractorVehicles


end

GO

