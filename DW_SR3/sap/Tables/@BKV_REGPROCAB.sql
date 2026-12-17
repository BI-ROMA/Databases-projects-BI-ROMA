CREATE TABLE [sap].[@BKV_REGPROCAB] (
    [_airbyte_raw_id]        VARCHAR (MAX)   NULL,
    [_airbyte_extracted_at]  BIGINT          NULL,
    [_airbyte_meta]          TEXT            NULL,
    [_airbyte_generation_id] BIGINT          NULL,
    [DocEntry]               BIGINT          NULL,
    [U_BKP_ID]               VARCHAR (MAX)   NULL,
    [CreateDate]             DATETIME        NULL,
    [U_BKP_FecIni]           DATETIME        NULL,
    [U_BKP_FecLim]           DATETIME        NULL,
    [U_BKP_TipBon]           VARCHAR (MAX)   NULL,
    [U_BKP_EstProm]          VARCHAR (MAX)   NULL,
    [U_BKP_OriProm]          VARCHAR (MAX)   NULL,
    [U_BKP_PromDesc]         VARCHAR (MAX)   NULL,
    [U_BKP_ValorPorc]        DECIMAL (38, 8) NULL,
    [cardcode]               VARCHAR (MAX)   NULL,
    [U_BKP_Proveedor]        VARCHAR (MAX)   NULL
);


GO

