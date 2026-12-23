CREATE TABLE [dw].[Sales] (
    [Period]              CHAR (6)        NOT NULL,
    [DateKey]             CHAR (8)        NOT NULL,
    [DocumentCode]        VARCHAR (30)    NOT NULL,
    [OrderCode]           VARCHAR (50)    NULL,
    [Item]                INT             NOT NULL,
    [ProductCode]         VARCHAR (20)    NULL,
    [CustomerCode]        VARCHAR (15)    NULL,
    [AddressCode]         VARCHAR (10)    NULL,
    [PortfolioCode]       VARCHAR (20)    NULL,
    [SellerCode]          INT             NULL,
    [WarehouseCode]       VARCHAR (10)    NULL,
    [PromotionCode]       VARCHAR (50)    NULL,
    [IsBonus]             SMALLINT        NOT NULL,
    [Unit]                NVARCHAR (20)   NULL,
    [Pieces]              NUMERIC (18, 4) NOT NULL,
    [UnitQuantity]        NUMERIC (18, 4) NOT NULL,
    [Quantity]            NUMERIC (18, 4) NOT NULL,
    [IGVPercent]          NUMERIC (19, 6) NULL,
    [DiscountPercentP]    NUMERIC (19, 6) NULL,
    [DiscountPWithoutIGV] NUMERIC (19, 6) NULL,
    [DiscountPWithIGV]    NUMERIC (19, 6) NULL,
    [DiscountPercentF]    NUMERIC (19, 6) NULL,
    [DiscountFWithoutIGV] NUMERIC (19, 6) NULL,
    [DiscountFWithIGV]    NUMERIC (19, 6) NULL,
    [PriceBeforeDiscount] NUMERIC (19, 6) NULL,
    [TotalSaleWithoutIGV] NUMERIC (19, 6) NULL,
    [TotalSaleWithIGV]    NUMERIC (19, 6) NULL,
    [Cost]                NUMERIC (19, 6) NULL,
    [TotalCostWithoutIGV] NUMERIC (19, 6) NULL,
    [TotalCostWithIGV]    NUMERIC (19, 6) NULL,
    [CreateDate]          DATETIME        NULL,
    [UpdateDate]          DATETIME        NULL
);
GO

CREATE CLUSTERED INDEX [IX_Sales_Period]
    ON [dw].[Sales]([Period] ASC, [DocumentCode] ASC, [Item] ASC);
GO
