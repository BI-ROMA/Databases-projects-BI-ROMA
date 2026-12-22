
CREATE PROCEDURE [Alicorp].[sp_ExtractorSellers1]
AS
BEGIN
    

    drop table if exists #ExtractorSellers


    ;with dt as (
        select distinct CodigoDistribuidor, CodigoVendedor SellerCode
        from Alicorp.ExtractorSales 
    )
    select
        CodigoDistribuidor = a.CodigoDistribuidor,
        CodigoVendedor = a.SellerCode,
        NombreVendedor = b.SellerName,
        DNIVendedor = '',
        CanalVendedor = e.ChannelName,

        CodigoSupervisor = c.SupervisorCode,
        NombreSupervisor = c.SupervisorName,
 
        CodigoMesa = d.TeamCode,
        NombreMesa = d.TeamName

    into #ExtractorSellers
    from dt a
    inner join BI.Datamart_Roma.dbo.DimSellers b on a.SellerCode = b.SellerCode
    inner join BI.Datamart_Roma.dbo.DimSupervisors c on b.IdSupervisor = c.IdSupervisor
    inner join BI.Datamart_Roma.dbo.DimTeams d on b.IdTeam = d.IdTeam
    inner join BI.Datamart_Roma.dbo.DimChannels e on b.IdChannel = e.IdChannel



    delete from Alicorp.ExtractorSellers


    insert into Alicorp.ExtractorSellers
    select * from #ExtractorSellers



END

GO

