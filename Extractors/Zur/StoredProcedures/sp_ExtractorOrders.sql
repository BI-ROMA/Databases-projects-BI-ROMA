CREATE procedure [Zur].[sp_ExtractorOrders]

as


BEGIN


    drop table if exists #ExtractorOrders, #ExtractorOrders_f

    select 
        SupplierCode,
        CompanyCode,
        CustomerCodeX,
        SellerCode,
        Origin,
        null OrderCode,
        DocumentDate OrderDate,
        case DocumentType when 'FA' then 'CANC' else 'APRO' end OrderStatus,
        '' ReasonCancel,
        DocumentType,
        DocumentNumber,
        DocumentDate,
        case DocumentType when 'FA' then 'CANC' else 'APRO' end DocumentStatus,
        ProductCode,
        SaleType ProductType,
        MinUnitQuantity,
        MinUnitType,
        MaxUnitQuantity,
        MaxUnitType,
        SaleWithoutTax,
        SaleWithTax,
        Discount,
        ProccessDate,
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
        ReferenceDocumentType
    into #ExtractorOrders
    from Zur.ExtractorSales





    update a
        set a.OrderCode = b.docentry 
    from #ExtractorOrders a
    left join BI.Datamart_Roma.dbo.DimDocuments b on 
        concat(left(case a.DocumentType when 'NC' then a.ReferenceDocumentType else a.DocumentType end,1), a.DocumentNumber) = concat(b.series, b.number)
   
   





    select 
        SupplierCode, CompanyCode, CustomerCodex, SellerCode, Origin, OrderCode,
        OrderDate, OrderStatus, ReasonCancel, DocumentType, DocumentNumber, DocumentDate,
        DocumentStatus, ProductCode, ProductType, min(MinUnitQuantity) MinUnitQuantity, MinUnitType, 
        max(MaxUnitQuantity) MaxUnitQuantity, MaxUnitType, sum(convert(decimal(18,4), SaleWithoutTax)) SaleWithoutTax, 
        sum(convert(decimal(18,4),SaleWithTax)) SaleWithTax, Discount, ProccessDate,
        '' ref1,
        '' ref2,
        '' ref3,
        '' ref4,
        '' ref5,
        '' ref6,
        '' ref7,
        '' ref8,
        '' ref9,
        '' ref10
    into #ExtractorOrders_f
    from #ExtractorOrders
    group by 
        SupplierCode, CompanyCode, CustomerCodex, SellerCode, Origin, OrderCode,
        OrderDate, OrderStatus, ReasonCancel, DocumentType, DocumentNumber, 
        DocumentDate, DocumentStatus, ProductCode, ProductType, 
        MinUnitType, MaxUnitType, Discount, ProccessDate




	delete from Zur.ExtractorOrders


	insert into Zur.ExtractorOrders
	select *  from #ExtractorOrders_f



END

GO

