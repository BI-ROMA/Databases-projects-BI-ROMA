
CREATE PROCEDURE [Clorox].[sp_ExtractorCustomers]
AS
BEGIN
    
    drop table if exists #ExtractorCustomers


    ;with dt as (
        select distinct CodigoDistribuidor, CodigoCliente
        from Clorox.ExtractorSales
    )
    select 
    
        CodigoDistribuidor = a.CodigoDistribuidor,
        CodigoCliente = a.CodigoCliente,
        NombreCliente = b.CustomerName,
        RUC = '',
        DNI = '',
        Giro = c.ChannelName,
        TipoNegocio = (case d.BusinessTypeName when 'NO DEFINIDO' then 'BODEGA' else d.BusinessTypeName end) ,
        Zona = '',
        Ruta = isnull('', ''),
        Distrito = f.DistrictName,
        CodigoVendedor = '',
        DiaVisita = '',
        Status = 'A',
        CodCorporativo = '',
        Mercado = ''
    into #ExtractorCustomers
    from dt a
    left join BI.Datamart_Roma.dbo.DimCustomers b on a.CodigoCliente = b.CustomerCodeX
    left join BI.Datamart_Roma.dbo.DimChannels c on b.IdChannel = c.IdChannel
    left join BI.Datamart_Roma.dbo.DimBusinessType d on b.IdBusinessType = d.IdBusinessType
    --left join BI.Datamart_Roma.dbo.DimRoutes e on b.IdRoute = e.IdRoute
    left join BI.Datamart_Roma.dbo.DimUbigeos f on b.IdUbigeo = f.IdUbigeo







    delete from Clorox.ExtractorCustomers




    insert into Clorox.ExtractorCustomers
    select * from #ExtractorCustomers



END

GO

