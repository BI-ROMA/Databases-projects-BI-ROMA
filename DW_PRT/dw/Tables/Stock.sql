CREATE TABLE [dw].[Stock] (
    [DateKey]          CHAR (8)        NOT NULL,
    [WarehouseCode]    VARCHAR (10)    NOT NULL,
    [SupplierCode]     VARCHAR (50)    NULL,
    [ProductCode]      VARCHAR (20)    NOT NULL,
    [Unit]             NVARCHAR (20)   NULL,
    [Pieces]           NUMERIC (18, 4) NULL,
    [UnitMaxCost]      NUMERIC (18, 4) NULL,
    [UnitMinCost]      NUMERIC (18, 4) NULL,
    [UnitMaxStock]     NUMERIC (18, 4) NULL,
    [UnitMinStock]     NUMERIC (18, 4) NULL,
    [UnitMaxCommitted] NUMERIC (18, 4) NULL,
    [UnitMinCommitted] NUMERIC (18, 4) NULL,
    [UnitMaxAvailable] NUMERIC (18, 4) NULL,
    [UnitMinAvailable] NUMERIC (18, 4) NULL,
    [CreateDate]       DATETIME        NULL,
    [UpdateDate]       DATETIME        NULL
);
GO
