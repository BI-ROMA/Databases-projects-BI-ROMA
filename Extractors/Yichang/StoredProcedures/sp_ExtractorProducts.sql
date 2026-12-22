CREATE procedure [Yichang].[sp_ExtractorProducts]
as

BEGIN

    drop table if exists #items, #ExtractorProducts

	;with dt as (
		select '10012' SupplierCode, CompanyCode, ProductCode from Yichang.ExtractorSales
		union 
		select '10012' SupplierCode, CompanyCode, ProductCode from Yichang.Extractorstock
	)select * into #items from dt ORDER BY 2
	

	select 
		a.*,
		b.ProductName,
		'' EAN,
		'' DUN,
		b.Pieces BoxFactor,
		CONVERT(decimal(18,4), 0) Weight,
		'P' FlagBonus,
		'1' Tax,
		isnull(convert(decimal(18,4),b.AvgCost), '0.0000') BuyPrice,
		isnull(convert(decimal(18,4),b.Retailprice), '0.0000') SalePrice,
		isnull(convert(decimal(18,4), (b.Retailprice + b.WholePrice)/2), '0.0000') AveragePrice,
		convert(varchar, getdate(),120) ProcessDate,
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
	inner join BI.Datamart_Roma.dbo.DimProducts b on a.ProductCode = b.ProductCode

    --select * from #ExtractorProducts 
    --select * from BI.Datamart_Roma.dbo.DimProducts  where codpro = 'Yichang316745'
	
	delete from Yichang.ExtractorProducts


	insert into Yichang.ExtractorProducts
	select * from #ExtractorProducts




END

GO

