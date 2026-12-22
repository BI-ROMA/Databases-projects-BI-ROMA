CREATE TABLE [Zur].[ExtractorOrders] (
    [SupplierCode]    VARCHAR (5)     NOT NULL,
    [CompanyCode]     VARCHAR (20)    NULL,
    [CustomerCodex]   VARCHAR (20)    NOT NULL,
    [SellerCode]      SMALLINT        NOT NULL,
    [Origin]          VARCHAR (14)    NOT NULL,
    [OrderCode]       INT             NULL,
    [OrderDate]       DATE            NOT NULL,
    [OrderStatus]     VARCHAR (4)     NOT NULL,
    [ReasonCancel]    VARCHAR (1)     NOT NULL,
    [DocumentType]    CHAR (2)        NULL,
    [DocumentNumber]  VARCHAR (30)    NOT NULL,
    [DocumentDate]    DATE            NOT NULL,
    [DocumentStatus]  VARCHAR (4)     NOT NULL,
    [ProductCode]     VARCHAR (20)    NOT NULL,
    [ProductType]     VARCHAR (1)     NOT NULL,
    [MinUnitQuantity] DECIMAL (18, 4) NULL,
    [MinUnitType]     CHAR (3)        NULL,
    [MaxUnitQuantity] DECIMAL (18, 4) NULL,
    [MaxUnitType]     CHAR (3)        NULL,
    [SaleWithoutTax]  DECIMAL (38, 4) NULL,
    [SaleWithTax]     DECIMAL (38, 4) NULL,
    [Discount]        DECIMAL (18, 4) NULL,
    [ProccessDate]    VARCHAR (30)    NULL,
    [ref1]            VARCHAR (1)     NOT NULL,
    [ref2]            VARCHAR (1)     NOT NULL,
    [ref3]            VARCHAR (1)     NOT NULL,
    [ref4]            VARCHAR (1)     NOT NULL,
    [ref5]            VARCHAR (1)     NOT NULL,
    [ref6]            VARCHAR (1)     NOT NULL,
    [ref7]            VARCHAR (1)     NOT NULL,
    [ref8]            VARCHAR (1)     NOT NULL,
    [ref9]            VARCHAR (1)     NOT NULL,
    [ref10]           VARCHAR (1)     NOT NULL
);


GO

