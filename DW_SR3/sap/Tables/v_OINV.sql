CREATE TABLE [sap].[v_OINV] (
    [_airbyte_raw_id]        VARCHAR (MAX)   NULL,
    [_airbyte_extracted_at]  BIGINT          NULL,
    [_airbyte_meta]          TEXT            NULL,
    [_airbyte_generation_id] BIGINT          NULL,
    [Address]                VARCHAR (MAX)   NULL,
    [SlpCode]                BIGINT          NULL,
    [TaxDate]                DATETIME        NULL,
    [CardCode]               VARCHAR (MAX)   NULL,
    [DocEntry]               BIGINT          NULL,
    [GroupNum]               BIGINT          NULL,
    [U_BKS_EM]               VARCHAR (MAX)   NULL,
    [DiscPrcnt]              DECIMAL (38, 8) NULL,
    [NumAtCard]              VARCHAR (MAX)   NULL,
    [U_BKP_TIPO]             VARCHAR (MAX)   NULL,
    [U_BPV_SERI]             VARCHAR (MAX)   NULL,
    [U_BKP_CANAL]            VARCHAR (MAX)   NULL,
    [U_BPV_NCON2]            VARCHAR (MAX)   NULL,
    [U_BKP_CODMESA]          VARCHAR (MAX)   NULL,
    [U_BKP_PEDNEXTEL]        BIGINT          NULL,
    [U_BKS_DOMICILIO]        VARCHAR (MAX)   NULL,
    [DocDate]                DATETIME        NULL,
    [CardName]               VARCHAR (MAX)   NULL,
    [DocTotal]               DECIMAL (38, 8) NULL,
    [DocStatus]              VARCHAR (MAX)   NULL,
    [InvntSttus]             VARCHAR (MAX)   NULL
);


GO

