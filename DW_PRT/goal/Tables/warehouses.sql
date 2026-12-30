CREATE TABLE [goal].[warehouses] (
    [_airbyte_raw_id]          VARCHAR (MAX) NULL,
    [_airbyte_extracted_at]    BIGINT        NULL,
    [_airbyte_meta]            TEXT          NULL,
    [_airbyte_generation_id]   BIGINT        NULL,
    [code]                     VARCHAR (MAX) NULL,
    [name]                     VARCHAR (MAX) NULL,
    [status]                   VARCHAR (MAX) NULL,
    [created_at]               DATETIME      NULL,
    [updated_at]               DATETIME      NULL,
    [id]                       BIGINT        NULL,
    [company_id]               BIGINT        NULL,
    [sunat_establishment_code] VARCHAR (MAX) NULL
);


GO

