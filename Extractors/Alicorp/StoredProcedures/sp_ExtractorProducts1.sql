
CREATE PROCEDURE [Alicorp].[sp_ExtractorProducts1]
AS
BEGIN


    drop table if exists #items, #ExtractorProducts

    ;with dt as (
        select CodigoDistribuidor,CodigoProducto ProductCode from Alicorp.ExtractorSales
        union 
        select CodigoDistribuidor, CodigoProducto ProductCode from Alicorp.Extractorstock
    )
    select 
        CodigoDistribuidor = a.CodigoDistribuidor,
        CodigoProducto = b.ProductCode,
        NombreProducto = b.ProductName,
        Proveedor = 'PM00000083',
        CodigoEAN13 = '',
        Grupo = '',
        SubGrupo1 = '',
        SubGrupo2 = '',
        SubGrupo3 = '',
        SubGrupo4 = '',
        SubGrupo5 = '',
        originProd = 'P',
        FactorUnidadesMinimas = convert(nvarchar, CONVERT(decimal(18,6), b.Pieces)),
        FactorUnidadesMaximas = convert(nvarchar, CONVERT(decimal(18,6), b.Pieces)),
        Bonificacion = (case b.Promotion when 'Y' then 1 else 0 end),
        PrecioCompra = convert(nvarchar, CONVERT(decimal(18,4), b.AvgCost)),
        PrecioPromedio = convert(nvarchar, CONVERT(decimal(18,4), b.RetailPrice))
    into #ExtractorProducts
    from dt a
    inner join BI.Datamart_Roma.dbo.DimProducts b on a.ProductCode = b.ProductCode

    

    delete from Alicorp.ExtractorProducts 

    insert into Alicorp.ExtractorProducts 
    select * from #ExtractorProducts



END

GO

