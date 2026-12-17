CREATE TABLE [sap].[PCH1] (
    [_airbyte_raw_id]        VARCHAR (MAX)   NULL,
    [_airbyte_extracted_at]  BIGINT          NULL,
    [_airbyte_meta]          TEXT            NULL,
    [_airbyte_generation_id] BIGINT          NULL,
    [Price]                  DECIMAL (38, 8) NULL,
    [LineNum]                BIGINT          NULL,
    [OcrCode]                VARCHAR (MAX)   NULL,
    [AcctCode]               VARCHAR (MAX)   NULL,
    [Currency]               VARCHAR (MAX)   NULL,
    [DocEntry]               BIGINT          NULL,
    [DiscPrcnt]              DECIMAL (38, 8) NULL,
    [LineTotal]              DECIMAL (38, 8) NULL,
    [NumPerMsr]              DECIMAL (38, 8) NULL,
    [Dscription]             VARCHAR (MAX)   NULL,
    [PriceBefDi]             DECIMAL (38, 8) NULL,
    [WhsCode]                VARCHAR (MAX)   NULL,
    [unitMsr]                VARCHAR (MAX)   NULL,
    [ItemCode]               VARCHAR (MAX)   NULL,
    [Quantity]               DECIMAL (38, 8) NULL,
    [unitMsr2]               VARCHAR (MAX)   NULL
);


GO

