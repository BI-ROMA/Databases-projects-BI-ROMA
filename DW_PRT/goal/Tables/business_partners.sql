CREATE TABLE [goal].[business_partners] (
    [_airbyte_raw_id]           VARCHAR (MAX) NULL,
    [_airbyte_extracted_at]     BIGINT        NULL,
    [_airbyte_meta]             TEXT          NULL,
    [_airbyte_generation_id]    BIGINT        NULL,
    [id]                        BIGINT        NULL,
    [name]                      VARCHAR (MAX) NULL,
    [email]                     VARCHAR (MAX) NULL,
    [status]                    VARCHAR (MAX) NULL,
    [tax_id]                    VARCHAR (MAX) NULL,
    [last_name]                 VARCHAR (MAX) NULL,
    [company_id]                BIGINT        NULL,
    [created_at]                DATETIME      NULL,
    [first_name]                VARCHAR (MAX) NULL,
    [updated_at]                DATETIME      NULL,
    [person_type]               VARCHAR (MAX) NULL,
    [customer_code]             VARCHAR (MAX) NULL,
    [tax_id_type_id]            BIGINT        NULL,
    [business_type_id]          BIGINT        NULL,
    [business_partner_group_id] BIGINT        NULL
);


GO

