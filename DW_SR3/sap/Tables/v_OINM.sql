CREATE TABLE [sap].[v_OINM] (
    [_airbyte_raw_id]        VARCHAR (MAX)   NULL,
    [_airbyte_extracted_at]  BIGINT          NULL,
    [_airbyte_meta]          TEXT            NULL,
    [_airbyte_generation_id] BIGINT          NULL,
    [InQty]                  DECIMAL (38, 8) NULL,
    [OutQty]                 DECIMAL (38, 8) NULL,
    [DocDate]                DATETIME        NULL,
    [ItemCode]               VARCHAR (MAX)   NULL,
    [Warehouse]              VARCHAR (MAX)   NULL
);


GO

