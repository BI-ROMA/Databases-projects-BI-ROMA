CREATE procedure [Andina].[sp_ExtractorCustomers]

AS

BEGIN

	drop table if exists #ExtractorCustomers

	
	select distinct 
		a.CodigoDistribuidor,
		a.IdCliente,
		[NombreCliente] = b.CustomerName,
		[DocIdentidadTipo] = c.IdTypeCode,
		[DocIdentidadNum] = b.IDNumber,
		[EstadoCliente] = 1,
		[Giro] = e.BusinessTypeName,
		[Direccion] = b.AddressName,
		[Distrito] = d.[DistrictName],
		[Departamento] = d.[DepartamentName],
		[Ubigeo] = d.UbigeoCode,
		[CodigoRuta] = a.CodigoRuta,
		[LineaCredito] = '0.00',
		[CCC] = 'Contado',
		[Telefono] = isnull(b.Phone, ''),
		[Latitud] = b.Latitude,
		[Longitud] = b.Longitude
	into #ExtractorCustomers
	from Andina.ExtractorSales a
	left join [BI].[Datamart_Roma].[dbo].[DimCustomers] b on a.IdCliente = CONCAT(b.CustomerCode, b.AddressCode)
	left join [BI].[Datamart_Roma].[dbo].[DimIDTypes] c on b.IdIDType = c.IdIDType
	left join [BI].[Datamart_Roma].[dbo].[DimUbigeos] d on b.IdUbigeo = d.IdUbigeo
	left join [BI].[Datamart_Roma].[dbo].[DimBusinessType] e on b.IdBusinessType = e.IdBusinessType
	--where a.CodigoDistribuidor = 'ANDINA'

	
	delete from [Andina]. [ExtractorCustomers]


	insert into [Andina]. [ExtractorCustomers]
	select * from #ExtractorCustomers



END

GO

