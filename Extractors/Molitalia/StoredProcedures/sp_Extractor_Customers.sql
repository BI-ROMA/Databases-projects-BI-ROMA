CREATE procedure [Molitalia].[sp_Extractor_Customers] as 


begin


	drop table if exists #Extractor_Customers

	select distinct
		[WarehouseCode] = a.WarehouseCode,
		[CustomerCode] = b.CustomerCode,
		[BusinessTypeCode] = c.BusinessTypeCode,
		[UbigeoCode] = d.UbigeoCode,
		[IDNumber] = b.IDNumber,
		[CustomerName] = b.CustomerName,
		[AddressName] = b.AddressName,
		[Latitude] = b.Latitude,
		[Longitude] = b.Longitude,
		[CreditLine] = b.CreditLine,
		[Day] = 1 ,
		[Frecuency] = 'S',
		[IdIDType] = b.IdIDType,
		[IdChannel] = b.IdChannel,
		[RouteCode] = ''--e.RouteCode
	into #Extractor_Customers
	from Molitalia.Extractor_Sales a
	inner join BI.Datamart_Roma.dbo.DimCustomers b on a.CustomerCode = b.CustomerCode and isnull('001', '002') = b.AddressCode
	inner join BI.Datamart_Roma.dbo.DimBusinessType c on b.IdBusinessType = c.IdBusinessType
	inner join BI.Datamart_Roma.dbo.DimUbigeos d on b.IdUbigeo = d.IdUbigeo
	--inner join BI.Datamart_Roma.dbo.DimRoutes e on b.IdRoute = e.IdRoute




	delete from Molitalia.Extractor_Customers


	insert into Molitalia.Extractor_Customers
	select *from #Extractor_Customers

	

end

GO

