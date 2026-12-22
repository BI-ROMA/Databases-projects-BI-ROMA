create procedure [Alicorp].[sp_ExtractorCustomers1] as

begin

    drop table if exists #ExtractorCustomers


    ;with dt as (
        select distinct CodigoDistribuidor, CodigoCliente
        from Alicorp.ExtractorSales
    )
    select 
    
        CodigoDistribuidor = a.CodigoDistribuidor,
        CodigoCliente = a.CodigoCliente,
        NombreCliente = b.CustomerName,
        RUC = b.IDNumber,
        DNI = '',
        Direccion = '',
        Canal = c.ChannelName,
        TipoNegocio = (case d.BusinessTypeName when 'NO DEFINIDO' then 'BODEGA' else d.BusinessTypeName end) ,
        Ruta = isnull(e.RouteCode, ''),
        Distrito = f.DistrictName,
        CodigoVendedor = '',
        DiaVisita = '',
        Georeferencia = '',
        Mercado = '',
        Referencia2 = '',
        Referencia3 = '',
        Referencia4 = '',
        Status = 'A'        
    into #ExtractorCustomers
    from dt a
    left join BI.Datamart_Roma.dbo.DimCustomers b on a.CodigoCliente = b.CustomerCodeX
    left join BI.Datamart_Roma.dbo.DimChannels c on b.IdChannel = c.IdChannel
    left join BI.Datamart_Roma.dbo.DimBusinessType d on b.IdBusinessType = d.IdBusinessType
    left join BI.Datamart_Roma.dbo.DimRoutes e on b.IdRoute = e.IdRoute
    left join BI.Datamart_Roma.dbo.DimUbigeos f on b.IdUbigeo = f.IdUbigeo



    --select * from BI.Datamart_Roma.dbo.DimCustomers



    delete from Alicorp.ExtractorCustomers




    insert into Alicorp.ExtractorCustomers
    select * from #ExtractorCustomers



end

GO

