CREATE procedure [Indupsa].[sp_ExtractorRoutes]

as


BEGIN

    drop table if exists #ExtractorRoutes

    select distinct
        '10013' SupplierCode,
        a.CompanyCode,
        a.CustomerCodex,
        a.SellerCode,
        c.TeamName,
        'ND' VisitDay,
        d.ZoneName,
        e.ChannelName,
        a.PortfolioCode,        
        'ND' Modulo,
        convert(varchar, getdate(),120) DateProcess,
        --'' Ref1,
		'' SellerZone,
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
    from Indupsa.ExtractorSales a
    inner join BI.Datamart_Roma.dbo.DimSellers b on a.SellerCode = b.SellerCode 
    inner join BI.Datamart_Roma.dbo.DimTeams c on b.IdTeam = c.IdTeam
    inner join BI.Datamart_Roma.dbo.DimTerritories d on b.IdTerritory = d.IdTerritory
    inner join BI.Datamart_Roma.dbo.DimChannels e on b.IdChannel = e.IdChannel

    --select * from #ExtractorRoutes


    delete from Indupsa.ExtractorRoutes


    insert into Indupsa.ExtractorRoutes
    select * from #ExtractorRoutes




END

GO

