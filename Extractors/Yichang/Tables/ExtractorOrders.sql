CREATE TABLE [Yichang].[ExtractorOrders] (
    [SupplierCode]    NVARCHAR (50) NOT NULL,
    [CompanyCode]     NVARCHAR (50) NULL,
    [CustomerCodex]   NVARCHAR (50) NOT NULL,
    [SellerCode]      NVARCHAR (50) NOT NULL,
    [Origin]          NVARCHAR (50) NOT NULL,
    [OrderCode]       NVARCHAR (50) NULL,
    [OrderDate]       NVARCHAR (50) NOT NULL,
    [OrderStatus]     NVARCHAR (50) NOT NULL,
    [ReasonCancel]    NVARCHAR (50) NOT NULL,
    [DocumentType]    NVARCHAR (50) NULL,
    [DocumentNumber]  NVARCHAR (50) NOT NULL,
    [DocumentDate]    NVARCHAR (50) NOT NULL,
    [DocumentStatus]  NVARCHAR (50) NOT NULL,
    [ProductCode]     NVARCHAR (50) NOT NULL,
    [ProductType]     NVARCHAR (50) NOT NULL,
    [MinUnitQuantity] NVARCHAR (50) NULL,
    [UnitMin]         NVARCHAR (50) NULL,
    [MaxUnitQuantity] NVARCHAR (50) NULL,
    [UnitMax]         NVARCHAR (50) NULL,
    [SaleWithoutTax]  NVARCHAR (50) NULL,
    [SaleWithTax]     NVARCHAR (50) NULL,
    [Discount]        NVARCHAR (50) NULL,
    [ProccessDate]    NVARCHAR (50) NULL,
    [ref1]            VARCHAR (1)   NOT NULL,
    [ref2]            VARCHAR (1)   NOT NULL,
    [ref3]            VARCHAR (1)   NOT NULL,
    [ref4]            VARCHAR (1)   NOT NULL,
    [ref5]            VARCHAR (1)   NOT NULL,
    [ref6]            VARCHAR (1)   NOT NULL,
    [ref7]            VARCHAR (1)   NOT NULL,
    [ref8]            VARCHAR (1)   NOT NULL,
    [ref9]            VARCHAR (1)   NOT NULL,
    [ref10]           VARCHAR (1)   NOT NULL
);


GO

