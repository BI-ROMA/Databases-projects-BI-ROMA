CREATE procedure [Molitalia].[sp_Extractor_Sellers_Supervisors] as 


begin

	drop table if exists #Extractor_Sellers_Supervisors

	;with dt as(
		
		select distinct a.WarehouseCode, RIGHT('0000' + CONVERT(VARCHAR, b.SupervisorCode), 4) SupervisorCode, b.SupervisorName	
		from Molitalia.Extractor_Sales a
		inner join BI.Datamart_Roma.dbo.DimSupervisors b on a.SupervisorCode = b.SupervisorCode

	)
	select *
	into #Extractor_Sellers_Supervisors
	from dt


	;with dt as(
		select distinct a.WarehouseCode, b.SellerCode, b.SellerName
		from Molitalia.Extractor_Sales a
		inner join BI.Datamart_Roma.dbo.DimSellers b on a.SellerCode = b.SellerCode
	)
	insert into #Extractor_Sellers_Supervisors
	select * from dt



	delete from Molitalia.Extractor_Sellers_Supervisors

	insert into Molitalia.Extractor_Sellers_Supervisors
	select * from #Extractor_Sellers_Supervisors


end

GO

