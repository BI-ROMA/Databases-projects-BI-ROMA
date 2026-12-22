CREATE procedure [Yichang].[sp_ExtractorSale] 


as

BEGIN

    drop table if exists #ExtractorSales





    ------------------------------------------------------------------------------------------------------------------------------------------------------
    --'object'
    ------------------------------------------------------------------------------------------------------------------------------------------------------
    select 
        '10012' SupplierCode,
        case a.IdWarehouse when 3 then '144657' when 2 then '145416' when 1 then '167825' when 6 then '188599' end CompanyCode,
        c.DocumentType,
        CONCAT(RIGHT(c.Series,LEN(c.Series)-1), c.Number) DocumentNumber,
        d.[Date],
        case c.DocumentType when 'NC' then 'Rechazo' else '' end ReasonCreditNote,
        'App - Te vendo' Origin,
        e.CustomerCodeX,
        f.ChannelName,
        k.BusinessTypeName,
        g.SellerCode,
        CASE f.ChannelName WHEN 'NINGUNO' THEN 'MINORISTA' ELSE f.ChannelName END  SellerChannelName,
        l.PortfolioCode,
        a.Item,
        h.ProductCode,
        convert(decimal(18,4), a.Quantity) MinUnitQuantity,
        h.UnitMin,
		convert(decimal(18,4), a.Quantity/h.Pieces) MaxUnitQuantity,
		h.UnitMax,
        'PEN' Currency,
        convert(decimal(18,4), a.TotalSaleWithoutIGV) SaleWithoutTax,
		convert(decimal(18,4), a.TotalSaleWithIGV) SaleWithTax,
		convert(decimal(18,4), a.DiscountPercentP) Discount,
        case a.IsBonus when 1 then 'B' else 'P' end BonusCode,
        '' ComboCode,
        '' PromotionCode,
        
        case c.DocumentType when 'NC' then j.DocumentType else '' end ReferenceDocumentType,
		case c.DocumentType when 'NC' then CONCAT(RIGHT(j.Series,LEN(j.Series)-1),j.Number) else '' end ReferenceDocumentNumber,
		case c.DocumentType when 'NC' then '1999-01-01' else '' end ReferenceDocumentDate,


        convert(varchar, getdate(),120) ProccessDate,
        '' ref1,
		'' ref2,
		'' ref3,
		'' ref4,
		'' ref5,
		'' ref6,
		'' ref7,
		'' ref8,
		'' ref9,
		'' ref10,
		convert(varchar(6), d.[Date], 112) Period
    into #ExtractorSales
    from BI.Datamart_Roma.dbo.Fact_Sales a
    inner join BI.Datamart_Roma.dbo.DimSuppliers b on a.IdSupplier = b.IdSupplier
    inner join BI.Datamart_Roma.dbo.DimDocuments c on a.IdDocument = c.IdDocument
    inner join BI.Datamart_Roma.dbo.DimDates d on a.DateKey = d.DateKey
    inner join BI.Datamart_Roma.dbo.DimCustomers e on a.IdCustomer = e.IdCustomer
    inner join BI.Datamart_Roma.dbo.DimChannels f on a.IdChannel = f.IdChannel
    inner join BI.Datamart_Roma.dbo.DimSellers g on a.IdSeller = g.IdSeller
    inner join BI.Datamart_Roma.dbo.DimProducts h on a.IdProduct = h.IdProduct
    inner join BI.Datamart_Roma.dbo.DimTerritories i on a.IdTerritory = i.IdTerritory 
    left join BI.Datamart_Roma.dbo.DimDocuments j on c.IdDocumentReference = j.IdDocument
    inner join BI.Datamart_Roma.dbo.DimBusinessType k on e.IdBusinessType = k.IdBusinessType
    inner join BI.Datamart_Roma.dbo.DimPortfolios l on a.IdPortfolio = l.IdPortfolio
    where a.DateKey >= convert(varchar, DATEADD(MONTH, DATEDIFF(MONTH, 0, GETDATE()) - 1, 0),112) and a.IdWarehouse in (1,2,3,6)
        and a.IdSupplier = 10 and a.IdSaleType = 2



    ------------------------------------------------------------------------------------------------------------------------------------------------------
    --'object'
    ------------------------------------------------------------------------------------------------------------------------------------------------------
    delete from Yichang.ExtractorSales

	--select * into Yichang.ExtractorSales from #ExtractorSales

    ------------------------------------------------------------------------------------------------------------------------------------------------------
    --'object'
    ------------------------------------------------------------------------------------------------------------------------------------------------------
	insert into Yichang.ExtractorSales
	select * from #ExtractorSales

END

GO

