CREATE procedure [Ajinomoto].[sp_ExtractorProducts]

as

BEGIN

    drop table if exists #items, #ExtractorProducts

    ;with dt as (
        select CodigoDistribuidor,CodigoProducto ProductCode from Ajinomoto.ExtractorSales
        union 
        select CodigoDistribuidor, CodigoProducto ProductCode from Ajinomoto.Extractorstock
    )
    select 
        CodigoDistribuidor = a.CodigoDistribuidor,
        CodigoProducto = b.ProductCode,
        NombreProducto = b.ProductName,
        Proveedor = 'PM00000080',
        Grupo = '',
        SubGrupo1 = '',
        SubGrupo2 = '',
        SubGrupo3 = '',
        SubGrupo4 = '',
        SubGrupo5 = '',
        FactorUnid = b.Pieces,
        FactorVta = b.Pieces,
        Bonificacion = (case b.Promotion when 'Y' then 1 else 0 end),
        Peso = convert(varchar, CONVERT(decimal(18,4), (b.Weight * b.Pieces))),
        PrecioCompra = convert(varchar, CONVERT(decimal(18,4), (b.AvgCost * b.Pieces))),
        PrecioSugerido = convert(varchar, CONVERT(decimal(18,4), (b.WholePrice * b.Pieces))),
        PrecioPromedio = convert(varchar, CONVERT(decimal(18,4), (b.RetailPrice * b.Pieces)))
    into #ExtractorProducts
    from dt a
    inner join BI.Datamart_Roma.dbo.DimProducts b on a.ProductCode = b.ProductCode

    


    delete from Ajinomoto.ExtractorProducts

    insert into Ajinomoto.ExtractorProducts
    select * from #ExtractorProducts


END

GO

