CREATE procedure [Zur].[sp_ExtractorCustomers]

AS

BEGIN


    drop table if exists #Extractorcustomers



	select distinct
		'10001' SupplierCode,
		a.CompanyCode,
		a.CustomerCodeX,
		b.CustomerName,
		e.IDTypeCode,
		b.IDNumber,
		b.AddressName,
		'ND' Market,
		'ND' Module,
		a.SellerChannelName,
		c.BusinessTypeName,
		'ND' BussinessSubType,
		d.UbigeoCode,
		d.DistrictName,
		'A' Status,
		0 X,
		0 Y,
		'ND' ParentCustomer,
		convert(date, b.CreateDate) DateIncome,
		convert(date, b.CreateDate) DateUpdate,
		convert(varchar, getdate(),120) DateProcess,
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
	into #ExtractorCustomers
	from zur.ExtractorSales a
	left join BI.Datamart_Roma.dbo.DimCustomers b on a.CustomerCodeX = b.CustomerCodeX
    inner join BI.Datamart_Roma.dbo.[DimBusinessType] c on b.IdBusinessType = c.IdBusinessType
    inner join BI.Datamart_Roma.dbo.[DimUbigeos] d on b.IdUbigeo = d.IdUbigeo
    inner join BI.Datamart_Roma.dbo.[DimIDTypes] e on b.IdIDType = e.IdIDType


    --select top 20 * from #ExtractorCustomers
    --SELECT TOP 10 * FROM BI.Datamart_Roma.dbo.DimCustomers



	delete from Zur.ExtractorCustomers



	insert into Zur.ExtractorCustomers
	select * from #ExtractorCustomers


END

GO

