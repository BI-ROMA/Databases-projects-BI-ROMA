create procedure Zur.sp_ExtractorRoutes

as

BEGIN

    
    drop table if exists #ExtractorRoutes

    select distinct
        '10001' SupplierCode,
        a.CompanyCode,
        a.CustomerCodeX,
        a.SellerCode,
        cc.TeamGroupName,
        'ND' VisitDay,
        d.ZoneName,
        e.ChannelName,
        a.Route,        
        'ND' Modulo,
        convert(varchar, getdate(),120) DateProcess,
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
    from zur.ExtractorSales a
    inner join BI.Datamart_Roma.dbo.DimSellers b on a.SellerCode = b.SellerCode 
    inner join BI.Datamart_Roma.dbo.DimTeams c on b.IdTeam = c.IdTeam
    inner join BI.Datamart_Roma.dbo.DimTeamGroups cc on c.IdTeamGroup = cc.IdTeamGroup
    inner join BI.Datamart_Roma.dbo.DimTerritories d on b.IdTerritory = d.IdTerritory
    inner join BI.Datamart_Roma.dbo.DimChannels e on b.IdChannel = e.IdChannel



    delete from Zur.ExtractorRoutes


    insert into Zur.ExtractorRoutes
    select * from #ExtractorRoutes

END

GO

