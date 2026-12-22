CREATE procedure [Zur].[sp_ExtractorStock]

as

BEGIN

    drop table if exists #ExtractorStock


    select
        '10001' SupplierCode,
        case a.IdWarehouse when 3 then '20537004381.ICA' when 2 then '20537004381.CHINCHA' when 1 then '20537004381.AYACUCHO' end CompanyCode,
        f.WarehouseCode,
        f.WarehouseName,
        c.ProductCode,
        'ND' Lot,
        '1991-01-01' DueDate,
        CONVERT(int, a.UnitMinStock) UnitMinStock,
        'PZA' UnitMin,
        CONVERT(decimal(18,4), a.UnitMaxStock) UnitMaxStock,
        a.Unit UnitMax,
        CONVERT(decimal(18,4), a.UnitMaxValuedStock) UnitMaxValuedStock,
        convert(varchar, getdate(),120) ProcessDate,
        

        0 IncomeConsumptionUnit,
		CONVERT(decimal(18,4),0) IncomeValues,
		0 SalesConsumptionUnit,
		CONVERT(decimal(18,4),0) SalesValues,
		0 OtherConsuMptionUnit,
		CONVERT(decimal(18,4),0) OtherValues,


        right(left(b.Datekey,6),2) Period,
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
    inner join BI.Datamart_Roma.dbo.DimDates b on a.Datekey = b.Datekey
    inner join BI.Datamart_Roma.dbo.DimProducts c on a.IdProduct = c.IdProduct
    inner join BI.Datamart_Roma.dbo.DimCategories d on a.IdCategory = d.IdCategory
    inner join BI.Datamart_Roma.dbo.DimSuppliers e on a.IdSupplier = e.IdSupplier
    inner join BI.Datamart_Roma.dbo.DimWarehouses f on a.IdWarehouse = f.IdWarehouse
    where b.Date =  convert(date, getdate()-1) and a.IdWarehouse in (1,2,3) and a.IdSupplier = 19





    delete from Zur.ExtractorStock

	insert into Zur.ExtractorStock
	select * from #ExtractorStock


END

GO

