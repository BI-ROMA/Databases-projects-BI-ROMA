CREATE procedure [Molitalia].[sp_Extractor_BusinessType] as 


begin



	drop table if exists #Extractor_BusinessType

	;with dt as (
		select distinct BusinessTypeCode, BusinessTypeName
		from BI.Datamart_Roma.dbo.DimBusinessType
	)
	select *
	into #Extractor_BusinessType
	from dt


	delete from Molitalia.Extractor_BusinessType


	insert into Molitalia.Extractor_BusinessType
	select * from #Extractor_BusinessType



end

GO

