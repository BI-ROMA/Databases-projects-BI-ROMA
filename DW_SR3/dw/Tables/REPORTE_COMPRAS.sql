CREATE TABLE [dw].[REPORTE_COMPRAS] (
    [Period]                    VARCHAR (6)     NOT NULL,
    [DateKey]                   CHAR (8)        NULL,
    [DocEntry]                  INT             NULL,
    [DocType]                   NVARCHAR (10)   NULL,
    [DocumentType]              NVARCHAR (10)   NULL,
    [Series]                    NVARCHAR (MAX)  NULL,
    [Number]                    NVARCHAR (MAX)  NULL,
    [WarehouseCode]             NVARCHAR (8)    NULL,
    [SupplierCode]              NVARCHAR (15)   NULL,
    [ProductCode]               NVARCHAR (20)   NULL,
    [Pieces]                    NUMERIC (18, 6) NULL,
    [UnitMax]                   NVARCHAR (20)   NULL,
    [UnitMin]                   NVARCHAR (5)    NULL,
    [DiscountPercent]           NUMERIC (18, 6) NULL,
    [UnitMaxCostBeforeDiscount] NUMERIC (18, 6) NULL,
    [UnitMinCostBeforeDiscount] NUMERIC (18, 6) NULL,
    [UnitMaxCost]               NUMERIC (18, 6) NULL,
    [UnitMinCost]               NUMERIC (18, 6) NULL,
    [UnitMaxCostOfficial]       NUMERIC (18, 6) NULL,
    [UnitMinCostOfficial]       NUMERIC (18, 6) NULL,
    [UnitMaxQuantity]           NUMERIC (18, 6) NULL,
    [UnitMinQuantity]           NUMERIC (18, 6) NULL,
    [TotalPurchase]             NUMERIC (18, 6) NULL
);


GO

