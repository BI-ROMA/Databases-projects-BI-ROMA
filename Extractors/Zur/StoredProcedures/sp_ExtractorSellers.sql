CREATE PROCEDURE [Zur].[sp_ExtractorSellers]

AS

BEGIN

    drop table if exists #ExtractorSellers



	select DISTINCT
		'10001' SupplierCode,
		a.CompanyCode,
		a.SellerCode,
		b.SellerName,
		'DNI' DocumentType,
		b.IDNumber,
		c.ChannelName,
		isnull(convert(date, b.CreateDate),'1991-01-01') DateIncome,
		isnull(convert(date,b.CreateDate),'1991-01-01') DateUpdate,
		convert(varchar, getdate(),120) DateProcess,
		0 Exclusive,
		d.SupervisorCode,
		d.SupervisorName,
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
	into #ExtractorSellers
	from Zur.ExtractorSales a
	left join BI.Datamart_Roma.dbo.DimSellers b on a.SellerCode = b.SellerCode
	left join BI.Datamart_Roma.dbo.DimChannels c on b.IdChannel = c.IdChannel
	left join BI.Datamart_Roma.dbo.DimSupervisors d on b.IdSupervisor = d.IdSupervisor

    --select * from BI.Datamart_Roma.dbo.DimSellers


	delete from Zur.ExtractorSellers



	insert into Zur.ExtractorSellers
	select * from #ExtractorSellers


END

GO

