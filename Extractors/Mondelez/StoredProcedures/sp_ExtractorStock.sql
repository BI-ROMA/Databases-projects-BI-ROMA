
CREATE procedure [Mondelez].[sp_ExtractorStock]

AS 

BEGIN

    
    
    drop table if exists #ExtractorStock, #DimProducts, #cost
    
    ------------------------------------------------------------------------------------------------------------------------------------------------------
    --'object'
    ------------------------------------------------------------------------------------------------------------------------------------------------------

    select
        [CodigoProveedor] = '10007' ,
		[CodigoDistribuidor] = case a.IdWarehouse when 1 then '101147200' when 2 then '101159777' when 3 then '101159836' when 8 then '300010842'  when 9 then '300010843' else '999999' end,
        [CodigoAlmacen] = f.WarehouseCode,
        [NombreAlmacen] = f.WarehouseName,
        [CodigoProducto] = c.ProductCode,
        [Lote] = 'ND',
		[FechaVencimiento] = '1991-01-01' ,

        [StockEnUnidadMinima] = convert(decimal(18,4), a.UnitMinStock),
        [UnidadDeMedidaMinima] = 'PZA',
        [StockEnUnidadMaxima] = convert(decimal(18,4), a.UnitMinStock),
        [UnidadDeMedidaMaxima] = a.Unit,

        [ValorStock] = convert(decimal(18,4), a.UnitMinStock),

        [FechaProceso] = convert(varchar, getdate(),120),

        [IngresosEnUnidadDeConsumo] = 0,
		[ValorIngresos] = convert(varchar, CONVERT(decimal(18,4),0)),
		[VentasEnUnidadDeConsumo] = 0,
		[ValorVentas] = convert(varchar, CONVERT(decimal(18,4),0)),

		[OtrosEnUnidadDeConsumo] = 0,
		[ValorOtros] = convert(varchar, CONVERT(decimal(18,4),0)),

		[Periodo] = right(left(a.DateKey,6),2),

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
    into #ExtractorStock
    from BI.Datamart_Roma.dbo.Fact_Stock a
    inner join BI.Datamart_Roma.dbo.DimDates b on a.DateKey = b.DateKey
    inner join BI.Datamart_Roma.dbo.DimProducts c on a.IdProduct = c.IdProduct
    inner join BI.Datamart_Roma.dbo.DimWarehouses f on a.IdWarehouse = f.IdWarehouse
    where b.[Date] =  convert(date, GETDATE() -1) and a.IdWarehouse in (1, 2, 3, 8, 9) and a.IdSupplier = 96


    ------------------------------------------------------------------------------------------------------------------------------------------------------
    --'object'
    ------------------------------------------------------------------------------------------------------------------------------------------------------
    delete a
    --select *
    from #ExtractorStock a
    where not exists (
        select 1 from Mondelez.Products_Unit b
        where b.ProductCode = a.CodigoProducto
    );

    


    ------------------------------------------------------------------------------------------------------------------------------------------------------
    --'object'
    ------------------------------------------------------------------------------------------------------------------------------------------------------
    update a set
        a.StockEnUnidadMinima = a.StockEnUnidadMinima * b.PiecesxUnit,
        a.StockEnUnidadMaxima = a.StockEnUnidadMinima * b.PiecesxUnit / b.PiecesSubUnitMin,
        a.ValorStock =a.StockEnUnidadMinima * b.PiecesxUnit * b.SubUnitCost
    from #ExtractorStock a
    inner join Mondelez.Products_Unit b on a.CodigoProducto = b.ProductCode  
    




    ------------------------------------------------------------------------------------------------------------------------------------------------------
    --'object'
    ------------------------------------------------------------------------------------------------------------------------------------------------------
  	delete from [Mondelez].ExtractorStock

    ------------------------------------------------------------------------------------------------------------------------------------------------------
    --'object'
    ------------------------------------------------------------------------------------------------------------------------------------------------------
	insert into [Mondelez].ExtractorStock
	select * from #ExtractorStock
    --where CodigoProducto = 'MDL019517'



END

GO

