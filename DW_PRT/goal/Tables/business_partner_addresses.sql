CREATE TABLE [goal].[business_partner_addresses] (
    [_airbyte_raw_id]        VARCHAR (MAX) NULL,
    [_airbyte_extracted_at]  BIGINT        NULL,
    [_airbyte_meta]          TEXT          NULL,
    [_airbyte_generation_id] BIGINT        NULL,
    [id]                     BIGINT        NULL,
    [code]                   VARCHAR (MAX) NULL,
    [phone]                  VARCHAR (MAX) NULL,
    [status]                 VARCHAR (MAX) NULL,
    [address]                VARCHAR (MAX) NULL,
    [company_id]             BIGINT        NULL,
    [coordinates]            VARCHAR (MAX) NULL,
    [ubigeo_code]            VARCHAR (MAX) NULL,
    [address_type]           VARCHAR (MAX) NULL,
    [customer_code]          VARCHAR (MAX) NULL,
    [territory_code]         VARCHAR (MAX) NULL,
    [business_partner_id]    BIGINT        NULL
);


GO
