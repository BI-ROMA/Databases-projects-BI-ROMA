CREATE TABLE [dw].[REPORTE_STOCK] (
    [Datekey]          CHAR (8)        COLLATE SQL_Latin1_General_CP850_CI_AS NULL,
    [WarehouseCode]    NVARCHAR (8)    COLLATE SQL_Latin1_General_CP850_CI_AS NOT NULL,
    [SupplierCode]     NVARCHAR (15)   COLLATE SQL_Latin1_General_CP850_CI_AS NULL,
    [ProductCode]      NVARCHAR (20)   COLLATE SQL_Latin1_General_CP850_CI_AS NOT NULL,
    [Unit]             NVARCHAR (20)   COLLATE SQL_Latin1_General_CP850_CI_AS NULL,
    [Pieces]           NUMERIC (18, 4) NULL,
    [UnitMaxCost]      NUMERIC (18, 4) NULL,
    [UnitMinCost]      NUMERIC (18, 4) NULL,
    [UnitMaxStock]     NUMERIC (18, 4) NULL,
    [UnitMinStock]     NUMERIC (18, 4) NULL,
    [UnitMaxCommitted] NUMERIC (18, 4) NULL,
    [UnitMinCommitted] NUMERIC (18, 4) NULL,
    [CreateDate]       DATE            NULL
);


GO

