CREATE procedure [Molitalia].[sp_Extractor_Bonifications] as 


begin


	drop table if exists #Extractor_Bonifications


	select 
		distinct
		[WarehouseCode] = a.WarehouseCode,
		[PromotionCode] = b.PromotionCode,
		[PromotionName] = b.PromotionName,
		[ProductCode] = a.ProductCode,
		[Factor] = b.Factor,
		[StartDate] = replace(convert(varchar, b.StartDate, 103), '-', '/'),
		[EndDate] = replace(convert(varchar, b.EndDate, 103), '-', '/')
	into #Extractor_Bonifications
	from Molitalia.Extractor_Sales a
	inner join BI.Datamart_Roma.dbo.DimPromotions b on a.PromotionCode = b.PromotionCode


	delete from Molitalia.Extractor_Bonifications


	insert into Molitalia.Extractor_Bonifications
	select *  from #Extractor_Bonifications


end

GO

