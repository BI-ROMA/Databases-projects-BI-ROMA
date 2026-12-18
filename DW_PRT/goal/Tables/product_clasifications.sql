CREATE TABLE [goal].[product_clasifications] (
    [_airbyte_raw_id]        VARCHAR (MAX) NULL,
    [_airbyte_extracted_at]  BIGINT        NULL,
    [_airbyte_meta]          TEXT          NULL,
    [_airbyte_generation_id] BIGINT        NULL,
    [code]                   VARCHAR (MAX) NULL,
    [name]                   VARCHAR (MAX) NULL,
    [level]                  BIGINT        NULL,
    [status]                 VARCHAR (MAX) NULL,
    [parent_id]              BIGINT        NULL,
    [created_at]             DATETIME      NULL,
    [updated_at]             DATETIME      NULL,
    [id]                     BIGINT        NULL,
    [company_id]             BIGINT        NULL
);


GO

