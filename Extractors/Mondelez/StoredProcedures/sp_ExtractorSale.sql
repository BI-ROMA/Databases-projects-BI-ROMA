
CREATE procedure [Mondelez].[sp_ExtractorSale] 


as

BEGIN


    drop table if exists #ExtractorSales, #ExtractorSales_Final

    ------------------------------------------------------------------------------------------------------------------------------------------------------
    --'object'
    ------------------------------------------------------------------------------------------------------------------------------------------------------
    select
        [CodigoProveedor] = '10007',
        [CodigoDistribuidor] = case a.IdWarehouse when 1 then '101147200' when 2 then '101159777' when 3 then '101159836' when 8 then '300010842' when 9 then '300010843' else '999999' end,

        [TipoDocumento] = c.DocumentType,
        [NroDocumento] = CONCAT(RIGHT(c.Series,LEN(c.Series)-1), c.Number) ,
        [FechaDocumento] = d.[Date],

        [MotivoNC] = case c.DocumentType when 'NC' then 'Rechazo' else '' end,
        [Origen] = 'App - Te vendo' ,

        [CodigoCliente] = e.CustomerCodeX,
        [CanalCliente] = f.ChannelName,
        [TipoNegocio] = TRIM(k.SubBusinessTypeName2),
        [CodigoVendedor] = g.SellerCode,
        [CanalVendedor] = f.ChannelName,


        [RutaLogica] = l.PortfolioCode,
        [NumeroItem] = a.Item,

        [CodigoProducto] = h.ProductCode,
        [CantidadUnidadMinima] = CONVERT(DECIMAL(18,4), a.Quantity),
        [TipoUnidadMinima] = 'PZA',
		[CantidadUnidadMaxima] = CONVERT(DECIMAL(18,4), a.Quantity),
		[TipoUnidadMaxima] = 'PQT',
        [Moneda] = 'PEN',


        [ImporteNetoSinImpuesto] = convert(decimal(18,4), a.TotalSaleWithoutIGV),
		[ImporteNetoConImpuesto] = convert(decimal(18,4), a.TotalSaleWithoutIGV) * 1.18,
		[Descuento] = convert(decimal(18,4), a.DiscountPercentP),


        [TipoVenta] = case a.IsBonus when 1 then 'B' else 'P' end,
        [CodCombo] = '',
        [CodPromocion] = '',
        
        [TipoDocumentoReferencia] = case c.DocumentType when 'NC' then j.DocumentType else '' end,
		[NroDocumentoReferencia ] = case c.DocumentType when 'NC' then CONCAT(RIGHT(j.Series,LEN(j.Series)-1),j.Number) else '' end,
		[FechaDocumentoReferencia] = case c.DocumentType when 'NC' then j.DocumentDate else '1900-01-01' end,



        [FechaProceso] = convert(varchar, getdate(),120) ,


        --'' ref1,
        [CanalVenta] = 'Off',
		--'' ref2,
        [CodigoAlmacen] = m.WarehouseCode,
		'' ref3,
		'' ref4,
		'' ref5,
		'' ref6,
		'' ref7,
		-- ref8,
        [ComposicionCombo] = '',
		--'' ref9,
        [DescripcionCombo] = '',
		'' ref10
		--convert(varchar(6), d.[Date], 112) Period
    into #ExtractorSales
    --select count(*)
    from BI.Datamart_Roma.dbo.Fact_Sales a
    inner join BI.Datamart_Roma.dbo.DimDocuments c on a.IdDocument = c.IdDocument
    inner join BI.Datamart_Roma.dbo.DimDates d on a.DateKey = d.DateKey
    inner join BI.Datamart_Roma.dbo.DimCustomers e on a.IdCustomer = e.IdCustomer
    inner join BI.Datamart_Roma.dbo.DimChannels f on a.IdChannel = f.IdChannel
    inner join BI.Datamart_Roma.dbo.DimHistorySellers g on g.[Period] = CASE WHEN DAY(GETDATE()) >= 5 then convert(char(6), getdate(), 112) else convert(char(6), getdate() -10, 112) end and a.IdSeller = g.IdSeller and g.Active = 'A'
    inner join BI.Datamart_Roma.dbo.DimProducts h on a.IdProduct = h.IdProduct --and h.ProductName not like '%MCH%'
    left join BI.Datamart_Roma.dbo.DimDocuments j on c.IdDocumentReference = j.IdDocument
    inner join BI.Datamart_Roma.dbo.DimBusinessType k on e.IdBusinessType = k.IdBusinessType
    inner join BI.Datamart_Roma.dbo.DimPortfolios l on a.IdPortfolio = l.IdPortfolio
    inner join BI.Datamart_Roma.dbo.DimWarehouses m on a.IdWarehouse = m.IdWarehouse
    where a.[Period] = CASE WHEN DAY(GETDATE()) >= 5 then convert(char(6), getdate(), 112) else convert(char(6), getdate() -10, 112) end and a.IdWarehouse in (1, 2, 3, 8, 9) and a.IdSupplier = 96 and a.IdSaleType in (1,2)

    
    
    ------------------------------------------------------------------------------------------------------------------------------------------------------
    --'object'
    ------------------------------------------------------------------------------------------------------------------------------------------------------
    select
        v.CodigoProveedor, v.CodigoDistribuidor, v.TipoDocumento, v.NroDocumento, v.FechaDocumento,
        v.MotivoNC, v.Origen, v.CodigoCliente, v.CanalCliente, v.TipoNegocio, v.CodigoVendedor,
        v.CanalVendedor, v.RutaLogica, v.NumeroItem,

        [CodigoProducto]         = isnull(c.ProductCode2, v.CodigoProducto),
        [CantidadUnidadMinima]   = convert(decimal(18,4), convert(decimal(18,4), v.CantidadUnidadMinima)   / isnull(c.n, 1)),
        v.TipoUnidadMinima,
        [CantidadUnidadMaxima]   =  convert(decimal(18,4), convert(decimal(18,4), v.CantidadUnidadMaxima)   / isnull(c.n, 1)),
        v.TipoUnidadMaxima, v.Moneda,
        [ImporteNetoSinImpuesto] =  convert(decimal(18,4),convert(decimal(18,4), v.ImporteNetoSinImpuesto) / isnull(c.n, 1)),
        [ImporteNetoConImpuesto] =  convert(decimal(18,4),convert(decimal(18,4), v.ImporteNetoConImpuesto) / isnull(c.n, 1)),
        [Descuento]              =  convert(decimal(18,4),convert(decimal(18,4), v.Descuento)              / isnull(c.n, 1)),

        v.TipoVenta, v.CodCombo, v.CodPromocion,
        v.TipoDocumentoReferencia, v.[NroDocumentoReferencia ], v.FechaDocumentoReferencia,
        v.FechaProceso, v.CanalVenta, v.CodigoAlmacen,
        v.ref3, v.ref4, v.ref5, v.ref6, v.ref7,
        c.Quantity ComposicionCombo, c.ProductCode DescripcionCombo, v.ref10
    into #ExtractorSales_Final
    from #ExtractorSales v
    left join (
        select
            pp.ProductCode, 
            pp.ProductName,-- <- columna del producto combo
            pp.ProductCode2, 
            pp.Quantity,-- <- columna del producto componente
            n = count(*) over (partition by pp.ProductCode)    -- cuántos componentes tiene el combo
        from Mondelez.Products_Promotion pp
    ) c on c.ProductCode = v.CodigoProducto collate SQL_Latin1_General_CP850_CI_AS;
    
    --SELECT top 100 * FROM #ExtractorSales_Final --> 111515
    update #ExtractorSales_Final set TipoVenta = 'M' where DescripcionCombo is not null
    update #ExtractorSales_Final set ComposicionCombo = '' where ComposicionCombo is null
    update #ExtractorSales_Final set DescripcionCombo = '' where DescripcionCombo is null
    --SELECT count(*) FROM #ExtractorSales_Final --> 111515


    ------------------------------------------------------------------------------------------------------------------------------------------------------
    --'object'
    ------------------------------------------------------------------------------------------------------------------------------------------------------
    delete a
    --select *
    from #ExtractorSales_Final a
    where not exists (
        select 1 from Mondelez.Products_Unit b
        where b.ProductCode = a.CodigoProducto COLLATE SQL_Latin1_General_CP1_CI_AS
    );

    /*
    ;with dt as (
        select distinct codigoproducto
        from #ExtractorSales_Final a
        where not exists (
            select * from Mondelez.Products_Unit b
            where b.ProductCode = a.CodigoProducto COLLATE SQL_Latin1_General_CP1_CI_AS
        )
    )
    select *
    from dt a
    inner join [BI].[Datamart_Roma].dbo.Dimproducts b on a.CodigoProducto = b.ProductCode collate SQL_Latin1_General_CP850_CI_AS

    */




    ------------------------------------------------------------------------------------------------------------------------------------------------------
    --'object'
    ------------------------------------------------------------------------------------------------------------------------------------------------------
    update a set 
        a.CantidadUnidadMinima = ROUND(a.CantidadUnidadMinima * b.PiecesxUnit, 4),
        a.TipoUnidadMinima = b.SubUnitMin,
        a.CantidadUnidadMaxima = ROUND(a.CantidadUnidadMaxima * b.PiecesxUnit / b.PiecesSubUnitMin, 4),
        a.TipoUnidadMaxima = b.UnitMin
    from #ExtractorSales_Final a
    inner join Mondelez.Products_Unit b on a.CodigoProducto = b.ProductCode COLLATE SQL_Latin1_General_CP1_CI_AS

    

    
    update a
        set a.RutaLogica = isnull(b.PortfolioCode2, 'ORM001')
    from #ExtractorSales_Final a
    left join Mondelez.Seller_Code b on a.RutaLogica = b.PortfolioCode COLLATE SQL_Latin1_General_CP1_CI_AS


   update #ExtractorSales_Final 
    set CanalCliente = 'MINORISTA',  CanalVendedor = 'MINORISTA' 
   where CodigoVendedor in (16, 3444)


        update #ExtractorSales_Final
                set CanalCliente = 'MINORISTA',  CanalVendedor = 'MINORISTA' 
        where CodigoCliente in (
        'CL00940427001',
        'CL00927918001',
        'CL00931022001',
        'CL00962120001',
        'CL00965357001',
        'CL00961726001',
        'CL00930646001',
        'CL00931759001',
        'CL00950082001',
        'CL00929562001',
        'CL00949212001',
        'CL00931022001',
        'CL00927813001',
        'CL00945774001',
        'CL00941489001',
        'CL00948111001',
        'CL00937589001',
        'CL00944803001',
        'CL00940797001',
        'CL00945730001',
        'CL00928003001'
        --'CL00937589001',
        --'CL00944803001'
        )

    update #ExtractorSales_Final
        set CanalCliente = 'MAYORISTA',  CanalVendedor = 'MAYORISTA' 
    where CodigoCliente in (
    'CL00951301001',
    --'CL00940797001',
    'CL00936960001',
    ---'CL00928003001',
    'CL00948491001',
    'CL00931287001',
    'CL00951301001'
    --'CL00937589001',
    --'CL00944803001'
    )

            --select a.*, b.CantidadUnidadMinima
    update a set a.ComposicionCombo = a.ComposicionCombo * b.CantidadUnidadMinima
    from #ExtractorSales_Final a
    inner join #ExtractorSales b on 
        a.CodigoDistribuidor = b.CodigoDistribuidor and 
        a.TipoDocumento = b.TipoDocumento and 
        a.NroDocumento = b.NroDocumento and
        a.CodigoCliente = b.CodigoCliente and 
        --a.CodigoVendedor = b.CodigoVendedor and
        a.DescripcionCombo = b.CodigoProducto collate SQL_Latin1_General_CP850_CI_AS
        where a.DescripcionCombo <> ''





    ------------------------------------------------------------------------------------------------------------------------------------------------------
    --'object'
    ------------------------------------------------------------------------------------------------------------------------------------------------------
    delete from Mondelez.ExtractorSales

    ------------------------------------------------------------------------------------------------------------------------------------------------------
    --'object'
    ------------------------------------------------------------------------------------------------------------------------------------------------------
	insert into Mondelez.ExtractorSales
	select * from #ExtractorSales_Final
    

END

GO

