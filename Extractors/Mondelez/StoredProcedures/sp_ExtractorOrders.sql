CREATE procedure [Mondelez].[sp_ExtractorOrders]
AS
BEGIN





    drop table if exists #ExtractorOrders, #ExtractorOrders_f





    select 
        CodigoProveedor,
        CodigoDistribuidor,
        CodigoCliente,
        CodigoVendedor,
        Origen,
        [CodigoPedido] = null,
        [FechaPedido] = FechaDocumento,
        [EstatusPedido] = case TipoDocumento when 'NC' then 'CANC' else 'APRO' end,
        [MotivoCancelacion] = '',
        TipoDocumento,
        [Documento] = NroDocumento,
        FechaDocumento,
        [EstatusDocumento] = case TipoDocumento when 'NC' then 'CANC' else 'APRO' end,
        NumeroItem,
        CodigoProducto,
        [TipoProducto] = TipoVenta,
        CantidadUnidadMinima,
        TipoUnidadMinima,
        CantidadUnidadMaxima,
        TipoUnidadMaxima,
        [ImportePedidoNetoSinImpuesto] = [ImporteNetoSinImpuesto],
        [ImportePedidoNetoConImpuesto] = [ImporteNetoConImpuesto],
        Descuento,
        FechaProceso,

        '' ref1,
        '' ref2,
        '' ref3,
        '' ref4,
        '' ref5,
        '' ref6,
        '' ref7,
        '' ref8,
        '' ref9,
        '' ref10,
        NroDocumentoReferencia
    into #ExtractorOrders
    from Mondelez.ExtractorSales

    



    update a
        set a.[CodigoPedido] = b.docentry 
    from #ExtractorOrders a
    left join BI.Datamart_Roma.dbo.DimDocuments b on concat(left(case a.TipoDocumento when 'NC' then a.NroDocumentoReferencia else a.TipoDocumento end,1), a.Documento) = concat(b.Series, b.Number)
   





    select 

        CodigoProveedor,	CodigoDistribuidor,	CodigoCliente,	CodigoVendedor,
        Origen,	CodigoPedido,	FechaPedido,	EstatusPedido,	MotivoCancelacion,	
        TipoDocumento,	Documento,	FechaDocumento,	EstatusDocumento,	NumeroItem,	
        CodigoProducto,	TipoProducto,	
        min(CantidadUnidadMinima) CantidadUnidadMinima,	TipoUnidadMinima,	
        max(CantidadUnidadMaxima) CantidadUnidadMaxima,	TipoUnidadMaxima,	
        sum(convert(decimal(18,4),ImportePedidoNetoSinImpuesto)) ImportePedidoNetoSinImpuesto,	
        sum(convert(decimal(18,4),ImportePedidoNetoConImpuesto)) ImportePedidoNetoConImpuesto,	
        Descuento,	FechaProceso,

        '' ref1,
        '' ref2,
        '' ref3,
        '' ref4,
        '' ref5,
        '' ref6,
        '' ref7,
        '' ref8,
        '' ref9,
        '' ref10
    into #ExtractorOrders_f
    from #ExtractorOrders
    group by 
        CodigoProveedor,	CodigoDistribuidor,	CodigoCliente,	CodigoVendedor,
        Origen,	CodigoPedido,	FechaPedido,	EstatusPedido,	MotivoCancelacion,	
        TipoDocumento,	Documento,	FechaDocumento,	EstatusDocumento,	NumeroItem,	
        CodigoProducto,	TipoProducto,	CantidadUnidadMinima,	TipoUnidadMinima,	
        CantidadUnidadMaxima,	TipoUnidadMaxima,	ImportePedidoNetoSinImpuesto,	
        ImportePedidoNetoConImpuesto,	Descuento,	FechaProceso















	delete from Mondelez.ExtractorOrders


	insert into Mondelez.ExtractorOrders
	select * from #ExtractorOrders_f



END

GO

