CREATE TABLE [sap].[gProc_gprog] (
    [_airbyte_raw_id]        VARCHAR (MAX)   NULL,
    [_airbyte_extracted_at]  BIGINT          NULL,
    [_airbyte_meta]          TEXT            NULL,
    [_airbyte_generation_id] BIGINT          NULL,
    [peso]                   DECIMAL (38, 8) NULL,
    [codem]                  VARCHAR (MAX)   NULL,
    [codjr]                  VARCHAR (MAX)   NULL,
    [soles]                  DECIMAL (38, 8) NULL,
    [CODZON]                 VARCHAR (MAX)   NULL,
    [fecdsp]                 DATE            NULL,
    [plaveh]                 VARCHAR (MAX)   NULL,
    [codprog]                BIGINT          NULL,
    [estprog]                VARCHAR (MAX)   NULL,
    [fecprog]                DATE            NULL,
    [pedidos]                BIGINT          NULL,
    [whscode]                VARCHAR (MAX)   NULL,
    [clientes]               BIGINT          NULL,
    [payment_code]           VARCHAR (MAX)   NULL,
    [confirmed]              VARCHAR (MAX)   NULL
);


GO

