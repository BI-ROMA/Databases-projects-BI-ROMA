CREATE procedure [Mondelez].[sp_ExtractorProducts]
as

BEGIN

    drop table if exists #items, #ExtractorProducts, #DimProducts

	------------------------------------------------------------------------------------------------------------------------------------------------------
    --'object'
    ------------------------------------------------------------------------------------------------------------------------------------------------------
	;with dt as (
		select '10007' [CodigoProveedor], [CodigoDistribuidor], [CodigoProducto] from Mondelez.ExtractorSales
		union 
		select '10007' [CodigoProveedor], [CodigoDistribuidor], [CodigoProducto] from Mondelez.Extractorstock
	)select * into #items from dt ORDER BY 2


	------------------------------------------------------------------------------------------------------------------------------------------------------
    --'object'
    ------------------------------------------------------------------------------------------------------------------------------------------------------
	select 
		a.*,
		[NombreProducto] = b.ProductName,
		
		[KNAC14] = isnull(b.ProductCodeX,''), 
		[EAN] = '',		
		
		[FactorCaja] = b.Pieces,
		[Peso] = CONVERT(decimal(18,4), b.Weight),

		[FlagBonificado] = 'P',
		[Afecto] = '1',

		[PrecioCompra] = isnull(convert(decimal(18,4),b.AvgCost), '0.0000') ,
		[PrecioSugerido] = isnull(convert(decimal(18,4),b.Retailprice), '0.0000') ,
		[PrecioPromedio] = isnull(convert(decimal(18,4), (b.Retailprice + b.WholePrice)/2), '0.0000'),
		
		[FechaProceso] = convert(varchar, getdate(),120),
		'' Ref1,
		'' Ref2,
		'' Ref3,
		'' Ref4,
		'' Ref5,
		'' Ref6,
		'' Ref7,
		'' Ref8,
		'' Ref9,
		'' Ref10
	into #ExtractorProducts
	from #items a
	inner join BI.Datamart_Roma.dbo.DimProducts b on a.CodigoProducto = b.ProductCode


	------------------------------------------------------------------------------------------------------------------------------------------------------
    --'object'
    ------------------------------------------------------------------------------------------------------------------------------------------------------
	update a 
		set 
			a.FactorCaja = convert(varchar, b.PiecesSubUnitMin),
			a.PrecioCompra = convert(varchar, b.SubUnitCost),
			a.PrecioSugerido = convert(varchar, b.SubUnitCost),
			a.PrecioPromedio = convert(varchar, b.SubUnitCost)
	from #ExtractorProducts a
	left join Mondelez.Products_Unit b on a.CodigoProducto = b.ProductCode collate SQL_Latin1_General_CP1_CI_AS



	------------------------------------------------------------------------------------------------------------------------------------------------------
    --'object'
    ------------------------------------------------------------------------------------------------------------------------------------------------------
	delete from Mondelez.ExtractorProducts

	------------------------------------------------------------------------------------------------------------------------------------------------------
    --'object'
    ------------------------------------------------------------------------------------------------------------------------------------------------------
	
	insert into Mondelez.ExtractorProducts
	select * from #ExtractorProducts



END

GO

