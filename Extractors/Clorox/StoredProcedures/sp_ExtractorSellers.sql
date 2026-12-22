
CREATE PROCEDURE [Clorox].[sp_ExtractorSellers]
AS
BEGIN
    

    drop table if exists #ExtractorSellers


    ;with dt as (
        select distinct CodigoDistribuidor, CodigoVendedor SellerCode
        from Clorox.ExtractorSales 
    )
    select
        CodigoDistribuidor = a.CodigoDistribuidor,
        CodigoVendedor = a.SellerCode,
        NombreVendedor = b.SellerName,
        Exclusivo = '',
        VendedorPadre = '',
        Supervisor = c.SupervisorName,
        CodigoMesa = d.TeamCode
    into #ExtractorSellers
    from dt a
    inner join BI.Datamart_Roma.dbo.DimSellers b on a.SellerCode = b.SellerCode
    inner join BI.Datamart_Roma.dbo.DimSupervisors c on b.IdSupervisor = c.IdSupervisor
    inner join BI.Datamart_Roma.dbo.DimTeams d on b.IdTeam = d.IdTeam



    delete from Clorox.ExtractorSellers


    insert into Clorox.ExtractorSellers
    select * from #ExtractorSellers



END

GO

