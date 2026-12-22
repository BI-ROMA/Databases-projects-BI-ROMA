CREATE procedure [Alicorp].[sp_Extractor_Sales]
as 

BEGIN

    
    drop table if exists #Extractor_Sale, #Fact_Sales--, #nc


	select * into #Fact_Sales
    from BI.Datamart_Roma.dbo.Fact_Sales
    where IdWarehouse in (1,2,3,6) and Period >=--between 202501 and 202503
		
        (
        case 
			when day(getdate()) <= 10 then Convert(Char(6), DateAdd(month, -1, Getdate()), 112) 
			else Convert(Char(6), Getdate(), 112) 
		end) and IdSupplier = 22 --or iddocument = 6482968
        
	--select * from #Fact_Sales where iddocument = 6482968 order by 1

    --select * from #Fact_Sales where IdDocument = 6252019

    select 
        FECHA_ENVIO = convert(varchar(10), getdate(), 103),
        FECHA_DOCUMENTO_VENTA = CASE when d.DocumentType = 'NC' then CONVERT(varchar(10), dd.DocumentDate, 103) else convert(varchar(10), d.DocumentDate, 103) end,
        COD_CLIENTE_SO = b.CustomerCodeX,
        CLIENTE_SO = b.CustomerName,
        COD_MATERIAL_DIST = c.ProductCode,
        MATERIAL_DIST = c.ProductName,
        COD_EAN_MATERIAL_PROVEEDOR = 'SIN ASIGNAR',
        COD_TIPO_DOCUMENTO = d.TypeSale,
        TIPO_DOCUMENTO = d.DocumentType,
        SERIE_DOCUMENTO = d.Series,
        NUMERO_DOCUMENTO = d.Number,
        COD_TIPO_VTA_DIST = 'PZA',
        TIPO_VTA_DIST = 'Piezas',
        VTA_CANT_DIST = CONVERT(varchar(50), a.Quantity),
        VTA_ML_DIST = CONVERT(varchar(50), a.TotalSaleWithoutIGV),
        DESCUENTO = CONVERT(varchar(50), case a.IsBonus when 1 then (a.Quantity*a.PriceBeforeDiscount) else a.DiscountFWithoutIGV end),
        PRECIO_UNITARIO_ML_DIST = CONVERT(varchar(50), a.PriceBeforeDiscount),
        FACTOR_UM = CONVERT(varchar(50), c.Pieces),
        VTA_CAJAS_DIST = CONVERT(varchar(50), (a.Quantity/c.Pieces)),
        VTA_UNID_MINI = CONVERT(varchar(50), a.Quantity),
        COD_VENDEDOR_SO = CONVERT(varchar(50), e.SellerCode),
        VENDEDOR_SO = e.SellerName,
        COD_SUPERVISOR_SO = f.SupervisorCode,
        SUPERVISOR_SO = f.SupervisorName,
        COD_JEFEVENTA_SO = ff.ManagerCode,
        JEFEVENTA_SO = ff.ManagerName,
        COD_MESA_SO = g.TeamCode,
        MESA_SO = g.TeamName,
        COD_RUTA_SO = j.PortfolioCode,
        RUTA_SO = j.PortfolioName,
        COD_ZONA_SO = k.TerritoryCode,
        ZONA_SO = k.TerritoryName,
        COD_DIAVISITA_SO = 'SIN ASIGNAR',
        DIAVISITA_SO = 'SIN ASIGNAR',
        COD_BONIFICACION = case a.IsBonus when 1 then 'B' else 'P' end,
        BONIFICACION = case a.IsBonus when 1 then 'Bonificación' else 'Producto' end,
        INDICADOR_COMBO = c.Promotion,
        CONDICION_COMPRA = 'CONTADO',
        LISTA_PRECIO = i.ChannelName
    into #Extractor_Sale
    from #Fact_Sales a
    inner join BI.Datamart_Roma.dbo.DimCustomers b on a.IdCustomer = b.IdCustomer
    inner join BI.Datamart_Roma.dbo.DimProducts c on a.IdProduct = c.IdProduct
    inner join BI.Datamart_Roma.dbo.DimDocuments d on a.IdDocument = d.IdDocument
    left join BI.Datamart_Roma.dbo.DimDocuments dd on d.IdDocumentReference = dd.IdDocument
    inner join BI.Datamart_Roma.dbo.DimSellers e on a.IdSeller = e.IdSeller
    inner join BI.Datamart_Roma.dbo.DimSupervisors f on a.IdSupervisor = f.IdSupervisor
    inner join BI.Datamart_Roma.dbo.DimManagers ff on a.IdManager = ff.IdManager
    inner join BI.Datamart_Roma.dbo.DimTeams g on a.IdTeam = g.IdTeam
    inner join BI.Datamart_Roma.dbo.DimSaleTypes h on a.IdSaleType = h.IdSaleType
    inner join BI.Datamart_Roma.dbo.DimChannels i on a.IdChannel = i.IdChannel
    inner join BI.Datamart_Roma.dbo.DimPortfolios j on a.IdPortfolio = j.IdPortfolio
	inner join BI.Datamart_Roma.dbo.DimTerritories k on a.IdTerritory = k.IdTerritory
    

    delete from Alicorp.Extractor_Sale




    insert into  Alicorp.Extractor_Sale
    select 
         'FECHA_ENVIO'
        ,'FECHA_DOCUMENTO_VENTA'
        ,'COD_CLIENTE_SO'
        ,'CLIENTE_SO'
        ,'COD_MATERIAL_DIST'
        ,'MATERIAL_DIST'
        ,'COD_EAN_MATERIAL_PROVEEDOR'
        ,'COD_TIPO_DOCUMENTO'
        ,'TIPO_DOCUMENTO'
        ,'SERIE_DOCUMENTO'
        ,'NUMERO_DOCUMENTO'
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
        ,'COD_JEFEVENTA_SO'
        ,'JEFEVENTA_SO'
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






    insert into Alicorp.Extractor_Sale
    select * from #Extractor_Sale


END

GO

