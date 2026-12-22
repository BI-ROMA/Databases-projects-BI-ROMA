CREATE procedure [Alicorp].[sp_Extractor_Stock]
as 

BEGIN
 
    
    drop table if exists #Extractor_Stock

    select 
        FECHA_ENVIO = CONVERT(varchar(10), getdate(), 103),
        FECHA_INVENTARIO = CONVERT(varchar(10), getdate(), 103) ,
        COD_ALMACEN_DIST = b.WarehouseCode,
        ALMACEN_DIST = b.WarehouseName,
        COD_MATERIAL_DIST = c.ProductCode,
        MATERIAL_DIST = c.ProductName,
        COD_EAN_MATERIAL_PROVEEDOR = 'SIN ASIGNAR',
        COD_TIPO_INVENTARIO_DIST = 'PZA',
        TIPO_INVENTARIO_DIST = 'Piezas',
        INV_CANT_DIST = CONVERT(varchar(50), a.UnitMinStock),
        INV_ML_DIST = CONVERT(varchar(50), a.UnitMinValuedStock),
        FACTOR_UM = CONVERT(varchar(50), a.Pieces),
        STOCK_CAJAS_DIST = CONVERT(varchar(50), a.UnitMaxStock),
        STOCK_UNID_MINI = CONVERT(varchar(50), a.UnitMinStock),
        COD_BONIFICACION = 'P',
        BONIFICACION ='Producto',
        FECHA_VENCIMIENTO = 'SIN ASIGNAR',
        TIPO_VENCIMIENTO = 'SIN ASIGNAR',
        NUMERO_LOTE = 'SIN ASIGNAR'
    into #Extractor_Stock
    from BI.Datamart_Roma.dbo.Fact_Stock a
    inner join BI.Datamart_Roma.dbo.DimWarehouses b on a.IdWarehouse = b.IdWarehouse
    inner join BI.Datamart_Roma.dbo.DimProducts c on a.IdProduct = c.IdProduct
    where a.DateKey = convert(char(8), getdate() -1, 112) and a.IdWarehouse in (1,2,3,6) and a.IdSupplier = 22

  
    delete from Alicorp.Extractor_Stock

    insert into Alicorp.Extractor_Stock
    select
       'FECHA_ENVIO'
      ,'FECHA_INVENTARIO'
      ,'COD_ALMACEN_DIST'
      ,'ALMACEN_DIST'
      ,'COD_MATERIAL_DIST'
      ,'MATERIAL_DIST'
      ,'COD_EAN_MATERIAL_PROVEEDOR'
      ,'COD_TIPO_INVENTARIO_DIST'
      ,'TIPO_INVENTARIO_DIST'
      ,'INV_CANT_DIST'
      ,'INV_ML_DIST'
      ,'FACTOR_UM'
      ,'STOCK_CAJAS_DIST'
      ,'STOCK_UNID_MINI'
      ,'COD_BONIFICACION'
      ,'BONIFICACION'
      ,'FECHA_VENCIMIENTO'
      ,'TIPO_VENCIMIENTO'
      ,'NUMERO_LOTE'

    insert into Alicorp.Extractor_Stock
    select * from #Extractor_Stock


END

GO

