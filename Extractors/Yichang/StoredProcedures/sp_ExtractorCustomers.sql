CREATE procedure [Yichang].[sp_ExtractorCustomers]

as


BEGIN


    drop table if exists #Extractorcustomers, #ExtractorCustomers_f


    select distinct
		'10012' SupplierCode,
		a.CompanyCode,
		a.CustomerCodeX,
		b.CustomerName CustomerName,
		d.IDTypeCode DocumentType,
		b.IDNumber DocumentNumber,
		b.AddressName CustomerAddress,
		'ND' Market,
		'ND' Module,
		a.SellerChannelName,
		e.BusinessTypeName,
		'ND' BussinessSubType,
		c.UbigeoCode,
		c.DistrictName Distrit,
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
	from Yichang.ExtractorSales a
	left join BI.Datamart_Roma.dbo.DimCustomers b on a.CustomerCodeX = b.CustomerCodeX
    left join BI.Datamart_Roma.dbo.DimUbigeos c on b.IdUbigeo = c.IdUbigeo
    left join BI.Datamart_Roma.dbo.DimIDTypes d on b.IdIDType = d.IdIDType
    left join BI.Datamart_Roma.dbo.DimBusinessType e on b.IdBusinessType = e.IdBusinessType




    ;with dt as (
    select *,
        ROW_NUMBER() OVER (PARTITION BY CustomerCodeX ORDER BY (SELECT NULL)) AS rn
    from #ExtractorCustomers
    )
    SELECT * 
    INTO #ExtractorCustomers_f
    FROM dt where rn = 1
    
	 
	delete from Yichang.ExtractorCustomers



	insert into Yichang.ExtractorCustomers
	select * from #ExtractorCustomers_f



END

GO

