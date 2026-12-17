CREATE TABLE [sap].[CRD1] (
    [_airbyte_raw_id]        VARCHAR (MAX)   NULL,
    [_airbyte_extracted_at]  BIGINT          NULL,
    [_airbyte_meta]          TEXT            NULL,
    [_airbyte_generation_id] BIGINT          NULL,
    [Street]                 VARCHAR (MAX)   NULL,
    [Address]                VARCHAR (MAX)   NULL,
    [CardCode]               VARCHAR (MAX)   NULL,
    [AdresType]              VARCHAR (MAX)   NULL,
    [LicTradNum]             VARCHAR (MAX)   NULL,
    [U_BKS_Refx]             DECIMAL (38, 8) NULL,
    [U_BKS_Refy]             DECIMAL (38, 8) NULL,
    [U_BKP_GRUPO]            VARCHAR (MAX)   NULL,
    [U_BKP_UBIGEO]           VARCHAR (MAX)   NULL
);


GO

