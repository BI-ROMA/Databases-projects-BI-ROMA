CREATE procedure [Alicorp].[sp_Extractor_Purchase]
as


begin


	   
    drop table if exists #Extractor_Purchase, #Fact_Purchase



	select * into #Fact_Purchase
    from BI.Datamart_Roma.dbo.Fact_Purchases
    where IdWarehouse in (1,2,3,6) and (Period >= (
		case 
			when day(getdate()) <= 10 then Convert(Char(6), DateAdd(month, -1, Getdate()), 112) 
			else Convert(Char(6), Getdate(), 112) 
		end) and IdSupplier = 22)



	select 
        FECHA_ENVIO = convert(varchar(10), getdate(), 103),
        FECHA_DOCUMENTO_COMPRA = convert(varchar(10), b.DocumentDate, 103),
		COD_TIPO_DOCUMENTO = b.TypeSale,
        TIPO_DOCUMENTO = b.DocumentType,
        SERIE_DOCUMENTO = b.Series,
        NUMERO_FACTURA = b.Number,
		NUMERO_GUIA = 'SIN ASIGNAR',
		COD_MATERIAL_DIST = c.ProductCode,
        MATERIAL_DIST = c.ProductName,
        COD_EAN_MATERIAL_PROVEEDOR = 'SIN ASIGNAR',
		COD_TIPO_MEDIDA = 'PZA',
		TIPO_MEDIDA = 'Pieza',
		CANTIDAD = a.UnitMinQuantity,
		VALORIZADO = a.TotalValued,
		COD_POS_ITEM = 'SIN ASIGNAR',
		POS_ITEM = 'SIN ASIGNAR',
		ENTREGA_NUMERO = 'SIN ASIGNAR',
		LOTE_NUMERO = 'SIN ASIGNAR',
		COD_TRANSPORTISTA = 'SIN ASIGNAR',
		TRANSPORTISTA = 'SIN ASIGNAR',
		REFERENCIA = d.WarehouseCode
	into #Extractor_Purchase
    from #Fact_Purchase a
	left join BI.Datamart_Roma.dbo.DimDocuments b on a.IdDocument = b.IdDocument
	left join BI.Datamart_Roma.dbo.DimProducts c on a.IdProduct = c.IdProduct
	left join BI.Datamart_Roma.dbo.DimWarehouses d on a.IdWarehouse = d.IdWarehouse




	delete from Alicorp.Extractor_Purchase


	insert into  Alicorp.Extractor_Purchase
    select 
	'FECHA_ENVIO',
	'FECHA_DOCUMENTO_COMPRA',
	'COD_TIPO_DOCUMENTO',
	'TIPO_DOCUMENTO',
	'SERIE_DOCUMENTO',
	'NUMERO_FACTURA',
	'NUMERO_GUIA',
	'COD_MATERIAL_DIST',
	'MATERIAL_DIST',
	'COD_EAN_MATERIAL_PROVEEDOR',
	'COD_TIPO_MEDIDA',
	'TIPO_MEDIDA',
	'CANTIDAD',
	'VALORIZADO',
	'COD_POS_ITEM',
	'POS_ITEM',
	'ENTREGA_NUMERO',
	'LOTE_NUMERO',
	'COD_TRANSPORTISTA',
	'TRANSPORTISTA',
	'REFERENCIA_EXT'



	insert into Alicorp.Extractor_Purchase
    select * from #Extractor_Purchase



end

GO

