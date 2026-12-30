CREATE TABLE [goal].[users] (
    [_airbyte_raw_id]        VARCHAR (MAX) NULL,
    [_airbyte_extracted_at]  BIGINT        NULL,
    [_airbyte_meta]          TEXT          NULL,
    [_airbyte_generation_id] BIGINT        NULL,
    [id]                     BIGINT        NULL,
    [email]                  VARCHAR (MAX) NULL,
    [status]                 VARCHAR (MAX) NULL,
    [username]               VARCHAR (MAX) NULL,
    [last_name]              VARCHAR (MAX) NULL,
    [company_id]             BIGINT        NULL,
    [created_at]             DATETIME      NULL,
    [first_name]             VARCHAR (MAX) NULL,
    [updated_at]             DATETIME      NULL
);
GO
