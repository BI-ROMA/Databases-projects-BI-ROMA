CREATE procedure [Gloria].[sp_ExtractorPortfolio]

AS

BEGIN



    declare @period char(6) = convert(char(6), GETDATE(), 112)

    drop table if exists #PortofolioDeprodeca, #ExtractorPortfolio

    select
        --'Distribuciones y Servicios Roma' CompanyName,
        b.CustomerCode,
        b.AddressCode,
        l.IDTypeCode,
        b.IDNumber,
        b.CustomerName,
        convert(date, b.CreateDate) CreateDate,
        b.AddressName,
        c.DistrictName,
        c.ProvinceName,
        c.DepartamentName,
        c.UbigeoCode,
        b.Longitude,
        isnull(b.Latitude, '') Latitude,
        b.Phone,
        '' Email,
        m.PortfolioCode,
        j.VisitDayFrequency,
        j.VisitDayCodeX,
        '1111' VisitWeekCode,
        'Active' Status,
        d.ChannelName,
        k.BusinessTypeName,
        k.SubBusinessTypeName,

        concat(h.TeamGroupName, d.ChannelName, n.TerritoryCode) TeamGroupName,
        
        e.SellerName,
        f.SupervisorName,
        '06:00' InitDateHour,
        '17:00' EndDateHour
    into #PortofolioDeprodeca  
    from BI.Datamart_Roma.dbo.Fact_Customers a
    inner join BI.Datamart_Roma.dbo.DimCustomers b on a.IdCustomer = b.IdCustomer
    inner join BI.Datamart_Roma.dbo.DimUbigeos c on b.IdUbigeo = c.IdUbigeo
    inner join BI.Datamart_Roma.dbo.DimChannels d on a.IdChannel = d.IdChannel
    inner join BI.Datamart_Roma.dbo.DimSellers e on a.IdSeller = e.IdSeller
    inner join BI.Datamart_Roma.dbo.DimSupervisors f on e.IdSupervisor = f.IdSupervisor
    inner join BI.Datamart_Roma.dbo.DimTeams g on a.IdTeam = g.IdTeam
    inner join BI.Datamart_Roma.dbo.DimTeamGroups h on g.IdTeamGroup = h.IdTeamGroup
    inner join BI.Datamart_Roma.dbo.DimVisitDay j on a.IdVisitDay = j.IdVisitDay
    inner join BI.Datamart_Roma.dbo.DimBusinessType k on b.IdBusinessType = k.IdBusinessType
    inner join BI.Datamart_Roma.dbo.DimIDTypes l on b.IdIDType = l.IdIDType
    inner join BI.Datamart_Roma.dbo.DimPortfolios m on e.IdPortfolio = m.IdPortfolio
    inner join BI.Datamart_Roma.dbo.DimTerritories n on a.IdTerritory = n.IdTerritory
    where a.[Period] = @period and a.IdTeam in (4, 8, 21, 22, 36, 37)




    select 
        a.*, 
        isnull(b.m6, 0) sm6, isnull(b.m5, 0) sm5, isnull(b.m4, 0) sm4,
        isnull(b.m3, 0) sm3, isnull(b.m2, 0) sm2, isnull(b.m1, 0) sm1,

        isnull(c.m6/1000, 0) wm6, isnull(c.m5/1000, 0) wm5, isnull(c.m4/1000, 0) wm4,
        isnull(c.m3/1000, 0) wm3, isnull(c.m2/1000, 0) wm2, isnull(c.m1/1000, 0) wm1,

        isnull(d.m6, 0) qm6, isnull(d.m5, 0) qm5, isnull(d.m4, 0) qm4,
        isnull(d.m3, 0) qm3, isnull(d.m2, 0) qm2, isnull(d.m1, 0) qm1,

        isnull(e.m6, 0) pm6, isnull(e.m5, 0) pm5, isnull(e.m4, 0) pm4,
        isnull(e.m3, 0) pm3, isnull(e.m2, 0) pm2, isnull(e.m1, 0) pm1

    into #ExtractorPortfolio
    from #PortofolioDeprodeca a
    left join Gloria.ExtractorGetSales b on b.TypeSale = 1 and concat(a.CustomerCode, a.AddressCode) = b.CustomerCodeX
    left join Gloria.ExtractorGetSales c on c.TypeSale = 2 and concat(a.CustomerCode, a.AddressCode) = c.CustomerCodeX
    left join Gloria.ExtractorGetSales d on d.TypeSale = 3 and concat(a.CustomerCode, a.AddressCode) = d.CustomerCodeX
    left join Gloria.ExtractorGetSales e on e.TypeSale = 4 and concat(a.CustomerCode, a.AddressCode) = e.CustomerCodeX



    delete from Gloria.ExtractorPortfolio

    insert into Gloria.ExtractorPortfolio
    select * from #ExtractorPortfolio

END

GO

