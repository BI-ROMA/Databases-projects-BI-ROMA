CREATE procedure [Indupsa].[sp_ExtractorOrders]
AS
BEGIN


    drop table if exists #ExtractorOrders, #ExtractorOrders_f


    select 
        SupplierCode,
        CompanyCode,
        CustomerCodeX,
        SellerCode,
        Origin,
        null OrderCode,
        DATE OrderDate,
        case DocumentType when 'FA' then 'CANC' else 'APRO' end OrderStatus,
        '' ReasonCancel,
        DocumentType,
        DocumentNumber,
        DATE DocumentDate,
        case DocumentType when 'FA' then 'CANC' else 'APRO' end DocumentStatus,
        Item,
        ProductCode,
        BonusCode ProductType,
        MinUnitQuantity,
        UnitMin,
        MaxUnitQuantity,
        UnitMax,
        SaleWithoutTax,
        SaleWithTax,
        Discount,
        ProccessDate,
        '' ref1,
        '' ComboCode,
        '' SellerZone,
        --'' ref2,
        --'' ref3,
        '' ref4,
        '' ref5,
        '' ref6,
        '' ref7,
        '' ref8,
        '' ref9,
        '' ref10,
        ReferenceDocumentType
    into #ExtractorOrders
    from Indupsa.ExtractorSales

    
    update a
        set a.OrderCode = b.docentry 
    from #ExtractorOrders a
    left join BI.Datamart_Roma.dbo.DimDocuments b on concat(left(case a.DocumentType when 'NC' then a.ReferenceDocumentType else a.DocumentType end,1), a.DocumentNumber) = concat(b.Series, b.Number)
   






    select 
        SupplierCode, CompanyCode, CustomerCodex, SellerCode, Origin, OrderCode,
        OrderDate, OrderStatus, ReasonCancel, DocumentType, DocumentNumber, DocumentDate,
        DocumentStatus, Item, ProductCode, ProductType, min(MinUnitQuantity) MinUnitQuantity, UnitMin, 
        max(MaxUnitQuantity) MaxUnitQuantity, UnitMax, sum(convert(decimal(18,4), SaleWithoutTax)) SaleWithoutTax, 
        sum(convert(decimal(18,4),SaleWithTax)) SaleWithTax, Discount, ProccessDate,
        '' ref1,
        ComboCode,
        SellerZone,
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
        DocumentDate, DocumentStatus, Item, ProductCode, ProductType, 
        UnitMin, UnitMax, Discount, ProccessDate, ComboCode, SellerZone




	delete from Indupsa.ExtractorOrders


	insert into Indupsa.ExtractorOrders
	select * from #ExtractorOrders_f



END

GO

