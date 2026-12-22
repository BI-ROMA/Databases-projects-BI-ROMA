CREATE procedure [Ajinomoto].[sp_ExtractorStock]

as

BEGIN
	
	drop table if exists #ExtractorStock

	select 
		CodigoDistribuidor = CONVERT(NVARCHAR, case a.IdWarehouse when 3 then '1000059021' else '1700000327' end),
		CodigoAlmacen = CONVERT(VARCHAR, b.WarehouseCode),
		NombreAlmacen = CONVERT(VARCHAR, b.WarehouseName),
		CodigoProveedor = CONVERT(VARCHAR, c.SupplierCode),
		Proveedor = 'JOHNSON & JOHNSON DEL PERU S.A.',
		CodigoProducto = CONVERT(VARCHAR, d.ProductCode),
		StockEnUnidadDeConsumo = CONVERT(VARCHAR, CONVERT(INT, a.UnitMinStock)),
		UnidadDeMedidaDeConsumo = 'PZA',
		StockEnUnidadDeCompra = CONVERT(VARCHAR, a.UnitMaxStock),
		UnidadDeMedidaDeCompra = CONVERT(VARCHAR, a.Unit),
		ValorStock = CONVERT(VARCHAR, a.UnitMinValuedStock),
		FechaStock = e.Date,
		IngresosEnUnidadDeConsumo = 0,
		ValorIngresos = '0.00',
		VentasEnUnidadDeConsumo = 0,
		ValorVentas = '0.00',
		OtrosEnUnidadDeConsumo = 0,
		ValorOtros = '0.00',
		Periodo = Month(e.Date)     
	into #ExtractorStock      
	from BI.Datamart_Roma.dbo.Fact_Stock a
	inner join BI.Datamart_Roma.dbo.DimWarehouses b on a.IdWarehouse = b.IdWarehouse
	inner join BI.Datamart_Roma.dbo.DimSuppliers c on a.IdSupplier = c.IdSupplier
	inner join BI.Datamart_Roma.dbo.DimProducts d on a.IdProduct = d.IdProduct
	inner join BI.Datamart_Roma.dbo.DimDates e on a.DateKey = e.DateKey
	where a.IdSupplier = 21 and a.IdWarehouse in (2,3) and e.Date = CONVERT(date, GETDATE() -1) and  b.IdWarehouse in (2,3)


	delete from [Ajinomoto].ExtractorStock

	insert into [Ajinomoto].ExtractorStock
	select * from #ExtractorStock
	




END

GO

