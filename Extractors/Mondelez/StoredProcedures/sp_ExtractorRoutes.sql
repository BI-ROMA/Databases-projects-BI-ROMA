CREATE procedure [Mondelez].[sp_ExtractorRoutes]

as


BEGIN

    drop table if exists #ExtractorRoutes

    select distinct
        [CodigoProveedor] = '10007',
        [CodigoDistribuidor] = a.CodigoDistribuidor,
        [CodigoCliente] = a.CodigoCliente,
        [CodigoVendedor] = a.CodigoVendedor,

        [FuerzaDeVenta] = c.TeamName,
        [FrecuenciaVisita] = convert(varchar(50), ''),
        
        [Zona] = d.ZoneName,
        [Mesa] = e.ChannelName,
        [RutaLogica] = a.RutaLogica,        
        [Modulo] = 'ND',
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
    into #ExtractorRoutes
    from [Mondelez].ExtractorSales a
    inner join BI.Datamart_Roma.dbo.DimSellers b on a.CodigoVendedor = b.SellerCode 
    inner join BI.Datamart_Roma.dbo.DimTeams c on b.IdTeam = c.IdTeam
    inner join BI.Datamart_Roma.dbo.DimTerritories d on b.IdTerritory = d.IdTerritory
    inner join BI.Datamart_Roma.dbo.DimChannels e on b.IdChannel = e.IdChannel
    inner join BI.Datamart_Roma.dbo.DimCustomers f on a.CodigoCliente = concat(f.CustomerCode, f.AddressCode)
    --inner join BI.Datamart_Roma.dbo.DimVisitDay g on f.IdVisitDay= g.IdVisitDay

    --select * from #ExtractorRoutes
    ;with dt as (
        select distinct c.CustomerCodeX, b.VisitDayCode
        from BI.Datamart_Roma.dbo.Fact_Portfolio a 
        inner join BI.Datamart_Roma.dbo.DimVisitDay b on a.IdVisitDay= b.IdVisitDay
        inner join BI.Datamart_Roma.dbo.DimCustomers c on a.IdCustomer = c.IdCustomer
   )
   update a
    set a.FrecuenciaVisita = isnull(b.VisitDayCode, '1234560')
    from #ExtractorRoutes a
    left join dt b on a.CodigoCliente = b.CustomerCodeX


    update #ExtractorRoutes     
        set FrecuenciaVisita = 'S' +
    CASE WHEN CHARINDEX('1', FrecuenciaVisita) > 0 THEN '1' ELSE '0' END +
    CASE WHEN CHARINDEX('2', FrecuenciaVisita) > 0 THEN '1' ELSE '0' END +
    CASE WHEN CHARINDEX('3', FrecuenciaVisita) > 0 THEN '1' ELSE '0' END +
    CASE WHEN CHARINDEX('4', FrecuenciaVisita) > 0 THEN '1' ELSE '0' END +
    CASE WHEN CHARINDEX('5', FrecuenciaVisita) > 0 THEN '1' ELSE '0' END +
    CASE WHEN CHARINDEX('6', FrecuenciaVisita) > 0 THEN '1' ELSE '0' END +
    CASE WHEN CHARINDEX('7', FrecuenciaVisita) > 0 THEN '1' ELSE '0' END
    

    delete from [Mondelez].ExtractorRoutes


    insert into [Mondelez].ExtractorRoutes
    select * from #ExtractorRoutes




END

GO

