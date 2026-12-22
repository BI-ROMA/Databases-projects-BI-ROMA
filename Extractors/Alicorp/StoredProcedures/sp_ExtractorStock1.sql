CREATE procedure [Alicorp].[sp_ExtractorStock1]
as 

BEGIN
 
    
    drop table if exists #ExtractorStock



    select 
        --CodigoDistribuidor = CONVERT(NVARCHAR, '1000018617'),
        CodigoDistribuidor = CONVERT(NVARCHAR, CASE 
                                WHEN a.IdWarehouse = 1 THEN '1000049409' 
                                WHEN a.IdWarehouse = 2 THEN '1000049410' 
                                WHEN a.IdWarehouse = 3 THEN '1000018617' 
                                WHEN a.IdWarehouse = 6 THEN '1000049431' 
                                ELSE 'xxxxxxxxxxx'
                            END),
        CodigoAlmacen = CONVERT(NVARCHAR, b.WarehouseCode),
        NombreAlmacen = CONVERT(NVARCHAR, b.WarehouseName),
        CodigoProducto = CONVERT(NVARCHAR, c.ProductCode),
        StockEnUnidadDeConsumo = CONVERT(NVARCHAR, convert(decimal(18,2), a.UnitMinStock)),
        UnidadDeMedidaDeConsumo = 'PZA',
        StockEnUnidadDeCompra = CONVERT(NVARCHAR, convert(decimal(18,2), a.UnitMaxStock)),
        UnidadDeMedidaDeCompra = CONVERT(NVARCHAR, a.Unit),

        StockMinimo = CONVERT(NVARCHAR, ''),
        StockMaximo = CONVERT(NVARCHAR, ''),
        StockTransito = CONVERT(NVARCHAR, ''),
        FechaStock = CONVERT(NVARCHAR, convert(date, getdate())),
        IngresosEnUnidadDeConsumo = CONVERT(NVARCHAR, 0),
        ValorIngresos = CONVERT(NVARCHAR, '0.00'),
        VentasEnUnidadDeConsumo = CONVERT(NVARCHAR, 0),
        ValorVentas = CONVERT(NVARCHAR, '0.00'),
        OtrosEnUnidadDeConsumo = CONVERT(NVARCHAR, 0),
        ValorOtros = CONVERT(NVARCHAR, 0)                            
    into #ExtractorStock
    from BI.Datamart_Roma.dbo.Fact_Stock a
    inner join BI.Datamart_Roma.dbo.DimWarehouses b on a.IdWarehouse = b.IdWarehouse
    inner join BI.Datamart_Roma.dbo.DimProducts c on a.IdProduct = c.IdProduct
    where a.DateKey = convert(char(8), getdate() -1, 112) and a.IdWarehouse in (1,2,3,6) and a.IdSupplier = 22




  
    delete from Alicorp.ExtractorStock


    insert into Alicorp.ExtractorStock
    select * from #ExtractorStock


END

GO

