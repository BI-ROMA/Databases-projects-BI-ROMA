CREATE TABLE [sap].[OPCH] (
    [_airbyte_raw_id]        VARCHAR (MAX) NULL,
    [_airbyte_extracted_at]  BIGINT        NULL,
    [_airbyte_meta]          TEXT          NULL,
    [_airbyte_generation_id] BIGINT        NULL,
    [Series]                 BIGINT        NULL,
    [DocType]                VARCHAR (MAX) NULL,
    [TaxDate]                DATETIME      NULL,
    [CardCode]               VARCHAR (MAX) NULL,
    [CardName]               VARCHAR (MAX) NULL,
    [DocEntry]               BIGINT        NULL,
    [U_BPP_MDCD]             VARCHAR (MAX) NULL,
    [U_BPP_MDMT]             VARCHAR (MAX) NULL,
    [U_BPP_MDSD]             VARCHAR (MAX) NULL,
    [U_BPP_MDSO]             VARCHAR (MAX) NULL,
    [U_BPP_MDTS]             VARCHAR (MAX) NULL,
    [U_BPP_MDVC]             VARCHAR (MAX) NULL,
    [U_BPP_MDTD]             VARCHAR (MAX) NULL
);


GO

