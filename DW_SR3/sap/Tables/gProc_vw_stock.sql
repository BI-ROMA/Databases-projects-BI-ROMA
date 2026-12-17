CREATE TABLE [sap].[gProc_vw_stock] (
    [_airbyte_raw_id]        VARCHAR (MAX)   NULL,
    [_airbyte_extracted_at]  BIGINT          NULL,
    [_airbyte_meta]          TEXT            NULL,
    [_airbyte_generation_id] BIGINT          NULL,
    [WhsCode]                VARCHAR (MAX)   NULL,
    [CardCode]               VARCHAR (MAX)   NULL,
    [ItemCode]               VARCHAR (MAX)   NULL,
    [NumInBuy]               DECIMAL (38, 8) NULL,
    [UnitCost]               DECIMAL (38, 8) NULL,
    [UnitStock]              DECIMAL (38, 8) NULL,
    [CreateDate]             DATETIME        NULL,
    [SalUnitMsr]             VARCHAR (MAX)   NULL,
    [PackageCost]            DECIMAL (38, 8) NULL,
    [PackageStock]           DECIMAL (38, 8) NULL,
    [UnitCommitted]          DECIMAL (38, 8) NULL,
    [PackageCommitted]       DECIMAL (38, 8) NULL
);


GO

