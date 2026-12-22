CREATE procedure [Quala].[sp_ExtractorStock]

AS 

BEGIN

    drop table if exists #ExtractorStock

    select 
        c.ProductCode, 
        c.ProductName, 
        'PZA' Unit,
        a.UnitMinStock Quantity, 
        convert(varchar, b.Date, 103) Date,
        case a.IdWarehouse when 1 then '03' when 2 then '02' when 3 then '01' when 6 then '04' else '99' end CompanyCode,
        b.Monthkey Period
	into #ExtractorStock
	from BI.Datamart_Roma.dbo.Fact_Stock a
	inner join BI.Datamart_Roma.dbo.DimDates b on a.Datekey = b.Datekey
	inner join BI.Datamart_Roma.dbo.DimProducts c on a.IdProduct = c.IdProduct
	where b.Date = convert(date, GETDATE() -1) and a.IdWarehouse in (1,2,3,6) and a.IdSupplier = 31



	delete from quala.ExtractorStock

	insert into quala.ExtractorStock
	select * from #ExtractorStock

END

GO

