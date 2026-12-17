CREATE TABLE [sap].[v_ORDR] (
    [_airbyte_raw_id]        VARCHAR (MAX)   NULL,
    [_airbyte_extracted_at]  BIGINT          NULL,
    [_airbyte_meta]          TEXT            NULL,
    [_airbyte_generation_id] BIGINT          NULL,
    [TaxDate]                DATETIME        NULL,
    [DocEntry]               BIGINT          NULL,
    [CANCELED]               VARCHAR (MAX)   NULL,
    [CardCode]               VARCHAR (MAX)   NULL,
    [CardName]               VARCHAR (MAX)   NULL,
    [DocStatus]              VARCHAR (MAX)   NULL,
    [U_BPV_SERI]             VARCHAR (MAX)   NULL,
    [U_BPV_NCON2]            VARCHAR (MAX)   NULL,
    [U_BKP_PEDNEXTEL]        BIGINT          NULL,
    [U_BKS_DOMICILIO]        VARCHAR (MAX)   NULL,
    [DocTotal]               DECIMAL (38, 8) NULL,
    [InvntSttus]             VARCHAR (MAX)   NULL
);


GO

