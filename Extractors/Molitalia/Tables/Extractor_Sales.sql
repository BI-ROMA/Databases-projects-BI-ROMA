CREATE TABLE [Molitalia].[Extractor_Sales] (
    [WarehouseCode]       NCHAR (10)      NULL,
    [CustomerCode]        VARCHAR (15)    NOT NULL,
    [Date]                VARCHAR (8000)  NULL,
    [SellerCode]          SMALLINT        NOT NULL,
    [SupervisorCode]      CHAR (4)        NOT NULL,
    [ProductCode]         VARCHAR (20)    NOT NULL,
    [Quantity]            INT             NULL,
    [TotalSaleWithoutIGV] DECIMAL (18, 2) NULL,
    [TeamCode]            CHAR (3)        NOT NULL,
    [RouteCode]           VARCHAR (20)    NULL,
    [IdSaleType]          SMALLINT        NOT NULL,
    [DocumentType]        VARCHAR (2)     NOT NULL,
    [DocumentNumber]      VARCHAR (25)    NOT NULL,
    [IsBonus]             SMALLINT        NOT NULL,
    [PromotionCode]       VARCHAR (50)    NULL,
    [ReturnReason]        VARCHAR (1)     NOT NULL,
    [DiscountPWithoutIGV] DECIMAL (18, 2) NULL,
    [TotalCostWithoutIGV] DECIMAL (18, 2) NULL
);


GO

