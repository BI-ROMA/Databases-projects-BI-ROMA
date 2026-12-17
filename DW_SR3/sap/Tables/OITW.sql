CREATE TABLE [sap].[OITW] (
    [_airbyte_raw_id]        VARCHAR (MAX)   NULL,
    [_airbyte_extracted_at]  BIGINT          NULL,
    [_airbyte_meta]          TEXT            NULL,
    [_airbyte_generation_id] BIGINT          NULL,
    [OnHand]                 DECIMAL (38, 8) NULL,
    [WhsCode]                VARCHAR (MAX)   NULL,
    [ItemCode]               VARCHAR (MAX)   NULL,
    [IsCommited]             DECIMAL (38, 8) NULL
);


GO

