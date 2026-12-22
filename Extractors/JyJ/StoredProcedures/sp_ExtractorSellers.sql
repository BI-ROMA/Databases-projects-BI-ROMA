CREATE procedure [JyJ].[sp_ExtractorSellers]
AS

BEGIN

	drop table if exists #ExtractorSellers


    ;with dt as (
        select distinct CodigoDistribuidor, CodigoVendedor SellerCode
        from JyJ.ExtractorSales 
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



    delete from JyJ.ExtractorSellers


    insert into JyJ.ExtractorSellers
    select * from #ExtractorSellers

END

GO

