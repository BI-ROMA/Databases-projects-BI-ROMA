CREATE procedure [Mondelez].[sp_ExtractorCustomers]

as


BEGIN


    drop table if exists #Extractorcustomers, #ExtractorCustomers_f


    select distinct
		[CodigoProveedor] = '10007',
		[CodigoDistribuidor] = a.CodigoDistribuidor,

		[CodigoCliente] = a.CodigoCliente,
		[NombreCliente] = b.CustomerName,
		
		[TipoDocumento] = d.IDTypeCode ,
		[NumeroDocumento] = b.IDNumber ,
		[Direccion] = b.AddressName ,

		[Mercado] = 'ND',
		[Modulo] = 'ND',


		[CanalCliente] = a.CanalCliente,
		[TipoNegocio] = e.SubBusinessTypeName2,

		
		[SubTipoNegocio] = 'ND',
		[Ubigeo] = c.UbigeoCode,
		[Distrito] = c.DistrictName,

	
		[Estatus] = 'A',
		[X] = b.Latitude,
		[Y] = b.Longitude,
		
		[CodigoPadre] = 'ND' ,
		
		[FechaIngreso] = convert(date, b.CreateDate),
		[FechaActualizacion] = convert(date, b.CreateDate) ,
		[FechaProceso] = convert(varchar, getdate(),120),
		
		'' Ref1,
		'' Ref2,
		'' Ref3,
		'' Ref4,
		'' Ref5,
		'' Ref6,
		'' Ref7,
		'' Ref8,
		'' Ref9,
		'' Ref10

	into #ExtractorCustomers
	from Mondelez.ExtractorSales a
	left join BI.Datamart_Roma.dbo.DimCustomers b on a.CodigoCliente = b.CustomerCodeX
    left join BI.Datamart_Roma.dbo.DimUbigeos c on b.IdUbigeo = c.IdUbigeo
    left join BI.Datamart_Roma.dbo.DimIDTypes d on b.IdIDType = d.IdIDType
    left join BI.Datamart_Roma.dbo.DimBusinessType e on b.IdBusinessType = e.IdBusinessType

	--select * from #ExtractorCustomers


    ;with dt as (
    select *,
        ROW_NUMBER() OVER (PARTITION BY [CodigoCliente] ORDER BY (SELECT NULL)) AS rn
    from #ExtractorCustomers
    )
    SELECT * 
    INTO #ExtractorCustomers_f
    FROM dt where rn = 1
    
	 
	delete from Mondelez.ExtractorCustomers



	insert into Mondelez.ExtractorCustomers
	select * from #ExtractorCustomers_f

	
	UPDATE [Extractors].[Mondelez].[ExtractorCustomers]
	SET Direccion = REPLACE(REPLACE(Direccion, CHAR(13), ' '), CHAR(10), ' ')


END

GO

