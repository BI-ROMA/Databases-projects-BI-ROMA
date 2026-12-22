CREATE procedure [Indupsa].[sp_ExtractorSellers]

as

BEGIN

    
	drop table if exists #ExtractorSellers



    select distinct
        '10013' SupplierCode,
		a.CompanyCode,
		a.SellerCode,
        b.SellerName,
        e.IDTypeCode,
        b.IDNumber,
        c.ChannelName,
        isnull(convert(date, b.CreateDate),'1991-01-01') DateIncome,
		isnull(convert(date, b.CreateDate),'1991-01-01') DateUpdate,
        convert(varchar, getdate(),120) DateProcess,
		0 Exclusive,
		d.SupervisorCode,
		d.SupervisorName,
        --'' Ref1,
		--'' Ref2,
		'' cLogicRoute,
		'' cLineRoute,
		case b.Active when 'A' then 'Activo' when 'I' then 'Inactivo' else '' end Active,
		'' SellerZone,
		'' Ref3,
		'' Ref4,
		'' Ref5,
		'' Ref6,
		'' Ref7,
		'' Ref8,
		'' Ref9,
		'' Ref10
    into #ExtractorSellers
    from Indupsa.ExtractorSales a 
    left join BI.Datamart_Roma.dbo.DimSellers b on a.SellerCode = b.SellerCode
    left join BI.Datamart_Roma.dbo.DimChannels c on b.IdChannel = c.IdChannel
    left join BI.Datamart_Roma.dbo.DimSupervisors d on b.IdSupervisor = d.IdSupervisor
    left join BI.Datamart_Roma.dbo.DimIDTypes e on b.IdIDType = e.IdIDType



	delete from Indupsa.ExtractorSellers



	insert into Indupsa.ExtractorSellers
	select * from #ExtractorSellers
	

END

GO

