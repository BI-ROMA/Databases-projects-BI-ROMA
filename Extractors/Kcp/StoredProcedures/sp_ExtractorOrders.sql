CREATE procedure [Kcp].[sp_ExtractorOrders]
as 

BEGIN

    
    drop table if exists #Extractor_Orders, #Fact_Orders, #nc


	select * into #Fact_Orders
    from BI.Datamart_Roma.dbo.Fact_DailySales
    where DateKey >= convert(char(8), getdate() -3, 112) and IdSupplier in  (5, 99)

    select 
        FECHA_ENVIO = convert(varchar(11), getdate(), 103),
        FECHA_PEDIDO_VENTA = convert(varchar(10), convert(date, cast(a.DateKey as varchar(8))), 103),    
        COD_CLIENTE_SO = b.CustomerCodeX,
        CLIENTE_SO = b.CustomerName,
        COD_MATERIAL_DIST = c.ProductCode,
        MATERIAL_DIST = c.ProductName,
        COD_PEDIDO = a.SaleOrder,
        STATUS_PEDIDO = 'APROBADO',
        ORIGEN_PEDIDO = 'TOMA PEDIDOS',
        FECHA_DESPACHO = convert(date, getdate(), 103),
        COD_TIPO_VTA_DIST = 'PZA',
        TIPO_VTA_DIST = 'Piezas',
        VTA_CANT_DIST = CONVERT(varchar(50), a.TotalUnits),
        VTA_ML_DIST = CONVERT(varchar(50), a.TotalWithIGV),
        DESCUENTO = CONVERT(varchar(50), '0'),--CONVERT(varchar(50), case a.IsBonus when 1 then (a.Quantity*a.PriceBeforeDiscount) else a.DiscountFWithoutIGV end),
        PRECIO_UNITARIO_ML_DIST = CONVERT(varchar(50), a.UnitPrice),
        FACTOR_UM = CONVERT(varchar(50), c.Pieces),
        VTA_CAJAS_DIST = CONVERT(varchar(50), (a.TotalUnits/c.Pieces)),
        VTA_UNID_MINI = CONVERT(varchar(50), a.TotalUnits),
        COD_VENDEDOR_SO = CONVERT(varchar(50), e.SellerCode),
        VENDEDOR_SO = e.SellerName,
        COD_SUPERVISOR_SO = f.SupervisorCode,
        SUPERVISOR_SO = f.SupervisorName,
        COD_MESA_SO = g.TeamCode,
        MESA_SO = g.TeamName,
        COD_RUTA_SO = j.PortfolioCode,
        RUTA_SO = j.PortfolioName,
        COD_ZONA_SO = k.TerritoryCode,
        ZONA_SO = k.TerritoryName,
        COD_DIAVISITA_SO = 'SIN ASIGNAR',
        DIAVISITA_SO = 'SIN ASIGNAR',
        COD_BONIFICACION = 'SIN ASIGNAR',
        BONIFICACION = 'SIN ASIGNAR',
        INDICADOR_COMBO = 'SIN ASIGNAR',
        CONDICION_COMPRA = 'SIN ASIGNAR',
        LISTA_PRECIO = i.ChannelName
    into #Extractor_Orders   
    from #Fact_Orders a
    inner join BI.Datamart_Roma.dbo.DimCustomers b on a.IdCustomer = b.IdCustomer
    inner join BI.Datamart_Roma.dbo.DimProducts c on a.IdProduct = c.IdProduct
    inner join BI.Datamart_Roma.dbo.DimDocuments d on a.IdDocument = d.IdDocument
    inner join BI.Datamart_Roma.dbo.DimSellers e on a.IdSeller = e.IdSeller
    inner join BI.Datamart_Roma.dbo.DimSupervisors f on a.IdSupervisor = f.IdSupervisor
    inner join BI.Datamart_Roma.dbo.DimTeams g on a.IdTeam = g.IdTeam
    inner join BI.Datamart_Roma.dbo.DimPortfolios j on a.IdPortfolio = j.IdPortfolio
	inner join BI.Datamart_Roma.dbo.DimTerritories k on a.IdTerritory = k.IdTerritory
    inner join BI.Datamart_Roma.dbo.DimChannels i on a.IdChannel = i.IdChannel
    
    
    ;with dt as 
    (
        select distinct SaleOrder, IdDeliverySheet 
        from BI.Datamart_Roma.dbo.DimDocuments
        where createdate >= convert(date, getdate()-3)
    )
    update a 
        set FECHA_DESPACHO = c.DeliveryDate
    --select *, c.DeliveryDate
    from #Extractor_Orders a
    left join dt b on a.COD_PEDIDO = b.SaleOrder
    left join BI.Datamart_Roma.dbo.DimDeliverySheet c on b.IdDeliverySheet = c.IdDeliverySheet
  

    --alter table [Kcp].[Extractor_Orders] alter column [FECHA_DOCUMENTO_VENTA] varchar(30)
    delete from Kcp.Extractor_Orders

    /*
    --select * from #Extractor_Orders
    select distinct COD_VENDEDOR_SO, VENDEDOR_SO
    from #Extractor_Orders
    order by 1
    */



    

    insert into  Kcp.Extractor_Orders
    select 
         'FECHA_ENVIO'
        ,'FECHA_PEDIDO_VENTA'
        ,'COD_CLIENTE_SO'
        ,'CLIENTE_SO'
        ,'COD_MATERIAL_DIST'
        ,'MATERIAL_DIST'
        ,'COD_PEDIDO'
        ,'STATUS_PEDIDO'
        ,'ORIGEN_PEDIDO'
        ,'FECHA_DESPACHO'
        ,'COD_TIPO_VTA_DIST'
        ,'TIPO_VTA_DIST'
        ,'VTA_CANT_DIST'
        ,'VTA_ML_DIST'
        ,'DESCUENTO'
        ,'PRECIO_UNITARIO_ML_DIST'
        ,'FACTOR_UM'
        ,'VTA_CAJAS_DIST'
        ,'VTA_UNID_MINI'
        ,'COD_VENDEDOR_SO'
        ,'VENDEDOR_SO'
        ,'COD_SUPERVISOR_SO'
        ,'SUPERVISOR_SO'
        ,'COD_MESA_SO'
        ,'MESA_SO'
        ,'COD_RUTA_SO'
        ,'RUTA_SO'
        ,'COD_ZONA_SO'
        ,'ZONA_SO'
        ,'COD_DIAVISITA_SO'
        ,'DIAVISITA_SO'
        ,'COD_BONIFICACION'
        ,'BONIFICACION'
        ,'INDICADOR_COMBO'
        ,'CONDICION_COMPRA'
        ,'LISTA_PRECIO'






    insert into Kcp.Extractor_Orders
    select * from #Extractor_Orders
    

END

GO

