

CREATE procedure [Andina].[sp_ExtractorSales] 

as

begin


	drop table if exists #ExtractorSales

	select 
		[CodigoDistribuidor] =  case a.IdWarehouse 
									when 3 then 'E5044'
									when 2 then 'E5043'
									when 1 then 'E5045'
									when 8 then 'E5391'
									else 'NO DEFINIDO'	
								end,
		[CodigoVendedor] = b.SellerCode,
		[CodigoSupervisor] = c.SupervisorCode,
		[IdCliente] = CONCAT(d.CustomerCode, d.AddressCode),
		[CodigoRuta] = '',--e.RouteCode,
		--[Fecha] = CONVERT(VARCHAR(10), CAST(f.DocumentDate AS DATE), 103),
		[Fecha] = CONVERT(VARCHAR, CONVERT(DATE, CAST(a.DateKey AS VARCHAR), 112), 103),
		[TipoDocumento] = f.DocumentType,
		[NumeroDocumento] = concat(f.Series, f.Number),
		[CodigoProducto] = g.ProductCode,
		[Bonificacion] = a.IsBonus,
		[CodigoAlmacen] = h.WarehouseCode,
		[Credito] = 0,
		[Anulado] = 0,
		[TipoVenta] = 'Venta',
		[Cantidad] = a.Quantity,
		[ValorUnitarioProducto] = a.PriceBeforeDiscount,
		[ValorCosto] = a.TotalCostWithoutIGV,
		[ValorVenta] = a.TotalSaleWithoutIGV,
		[TotalVentaIGV] = a.TotalSaleWithIGV,
		[CodigoVehiculo] = convert(varchar(50), 'XXXXX')
	into #ExtractorSales
	from BI.Datamart_Roma.dbo.Fact_Sales a
	left join BI.Datamart_Roma.dbo.DimSellers b on a.IdSeller = b.IdSeller
	left join BI.Datamart_Roma.dbo.DimSupervisors c on a.IdSupervisor = c.IdSupervisor
	left join BI.Datamart_Roma.dbo.DimCustomers d on a.IdCustomer = d.IdCustomer
	--left join BI.Datamart_Roma.dbo.DimRoutes e on d.IdRoute= e.IdRoute
	left join BI.Datamart_Roma.dbo.DimDocuments f on a.IdDocument = f.IdDocument
	left join BI.Datamart_Roma.dbo.DimProducts g on a.IdProduct = g.IdProduct
	left join BI.Datamart_Roma.dbo.DimWarehouses h on a.IdWarehouse = h.IdWarehouse
	--left join BI.Datamart_Roma.dbo.DimDeliverySheet on a.IdWarehouse = I.IdWarehouse
	where [Period] >= FORMAT(EOMONTH(DATEADD(MONTH, -2, getdate())) , 'yyyyMM') and a.IdSupplier = 94 and a.IdSaleType = 2
	




		

		update a
			set a.CodigoVehiculo = c.License
		from #ExtractorSales a
		left join [BI].[Datamart_Roma].[dbo].[DimDocuments] b on a.NumeroDocumento = concat(b.Series, b.Number)
		left join [BI].[Datamart_Roma].[dbo].[DimDeliverySheet] c on b.IdDeliverySheet = c.IdDeliverySheet




	delete from [Andina].[ExtractorSales]


	insert into [Andina].[ExtractorSales]
	select * from #ExtractorSales


end

GO

