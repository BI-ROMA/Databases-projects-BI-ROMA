CREATE TABLE [sap].[gProc_vw_documents] (
    [_airbyte_raw_id]        VARCHAR (MAX) NULL,
    [_airbyte_extracted_at]  BIGINT        NULL,
    [_airbyte_meta]          TEXT          NULL,
    [_airbyte_generation_id] BIGINT        NULL,
    [serie]                  VARCHAR (MAX) NULL,
    [number]                 VARCHAR (MAX) NULL,
    [DocDate]                DATETIME      NULL,
    [DocEntry]               BIGINT        NULL,
    [TipoDocumento]          VARCHAR (MAX) NULL,
    [reason]                 BIGINT        NULL
);


GO

