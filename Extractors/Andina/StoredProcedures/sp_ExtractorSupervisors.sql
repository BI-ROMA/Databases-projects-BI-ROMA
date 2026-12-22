
CREATE procedure [Andina].[sp_ExtractorSupervisors]
AS

BEGIN



	drop table if exists #ExtractorSupervisors



	select distinct
		a.CodigoDistribuidor,
		a.CodigoSupervisor,
		[NombreSupervisor] =b.SupervisorName
	into #ExtractorSupervisors
	from [Andina].[ExtractorSales] a
	left join [BI].[Datamart_Roma].[dbo].[DimSupervisors] b on a.CodigoSupervisor = b.SupervisorCode




	delete from [Andina].[ExtractorSupervisors]



	insert into [Andina].[ExtractorSupervisors]
	select * from #ExtractorSupervisors



END

GO

