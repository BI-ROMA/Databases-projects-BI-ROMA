CREATE procedure [Mondelez].[sp_ExtractorSellers]

as

BEGIN

    

	drop table if exists #ExtractorSellers



    select distinct
        [CodigoProveedor] = '10007',
		[CodigoDistribuidor] = a.CodigoDistribuidor,
		
		[CodigoVendedor] = a.CodigoVendedor,
        [NombreVendedor] = b.SellerName,
        [TipoDocumento] = e.IDTypeCode,
        [NumeroDocumento] = b.IDNumber,
        [Canal] = c.ChannelName,
        
		[FechaIngreso] = isnull(convert(date, b.CreateDate),'1991-01-01'),
		[FechaActualizacion] = isnull(convert(date, b.CreateDate),'1991-01-01'),
        [FechaProceso] = convert(varchar, getdate(),120),

		[Exclusivo] = '1',

		[CodigoSupervisor] = d.SupervisorCode,
		[NombreSupervisor] = d.SupervisorName,

		[CRutaLogica] = a.RutaLogica,
		[CLineaLogica] = '',

		[EstadoVendedor] = b.Active,

        --'' Ref1,
		'' Ref2,
		'' Ref3,
		'' Ref4,
		'' Ref5,
		'' Ref6,
		'' Ref7,
		'' Ref8,
		'' Ref9,
		'' Ref10
    into #ExtractorSellers
    from Mondelez.ExtractorSales a 
    left join BI.Datamart_Roma.dbo.DimSellers b on a.CodigoVendedor = b.SellerCode
    left join BI.Datamart_Roma.dbo.DimChannels c on b.IdChannel = c.IdChannel
    left join BI.Datamart_Roma.dbo.DimSupervisors d on b.IdSupervisor = d.IdSupervisor
    left join BI.Datamart_Roma.dbo.DimIDTypes e on b.IdIDType = e.IdIDType


	update #ExtractorSellers
		set Canal = 'MINORISTA'
	where CodigoVendedor in (3444, 16)

	delete from Mondelez.ExtractorSellers



	insert into Mondelez.ExtractorSellers
	select * from #ExtractorSellers
	

END

GO

