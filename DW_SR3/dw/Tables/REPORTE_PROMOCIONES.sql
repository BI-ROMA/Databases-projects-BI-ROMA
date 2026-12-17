CREATE TABLE [dw].[REPORTE_PROMOCIONES] (
    [Period]              CHAR (6)        NULL,
    [DateKey]             CHAR (8)        NULL,
    [SupplierCode]        VARCHAR (20)    NULL,
    [TerritoryCode]       CHAR (2)        NOT NULL,
    [ChannelCode]         CHAR (6)        NULL,
    [SaleOrder]           BIGINT          NOT NULL,
    [CustomerCode]        NVARCHAR (15)   NULL,
    [AddressCode]         INT             NULL,
    [SellerCode]          INT             NOT NULL,
    [Series]              NVARCHAR (10)   NOT NULL,
    [Number]              NVARCHAR (20)   NOT NULL,
    [ProductCode]         VARCHAR (20)    NULL,
    [PromotionCode]       VARCHAR (50)    NULL,
    [Anulado]             VARCHAR (2)     NOT NULL,
    [QuantityPurchase]    NUMERIC (18, 6) NULL,
    [QuantityPromotions]  NUMERIC (18, 6) NULL,
    [QuantityBonus]       NUMERIC (18, 6) NULL,
    [Cost]                NUMERIC (18, 6) NULL,
    [PriceBeforeDiscount] NUMERIC (18, 6) NULL,
    [Discount]            NUMERIC (18, 6) NULL,
    [Price]               NUMERIC (18, 6) NULL,
    [TotalSale]           NUMERIC (18, 6) NULL
);


GO

