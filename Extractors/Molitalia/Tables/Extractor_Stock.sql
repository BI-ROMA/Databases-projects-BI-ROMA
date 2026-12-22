CREATE TABLE [Molitalia].[Extractor_Stock] (
    [WarehouseCode] VARCHAR (10)    NULL,
    [ProductCode]   VARCHAR (20)    NOT NULL,
    [Date]          VARCHAR (8000)  NULL,
    [Quantity]      NUMERIC (18, 3) NULL,
    [ValuedStock]   NUMERIC (18, 2) NULL
);


GO

