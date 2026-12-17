CREATE TABLE [goal].[corporate_calendar_holidays] (
    [_airbyte_raw_id]        VARCHAR (MAX) NULL,
    [_airbyte_extracted_at]  BIGINT        NULL,
    [_airbyte_meta]          TEXT          NULL,
    [_airbyte_generation_id] BIGINT        NULL,
    [id]                     BIGINT        NULL,
    [date]                   DATE          NULL,
    [name]                   VARCHAR (MAX) NULL,
    [status]                 VARCHAR (MAX) NULL,
    [company_id]             BIGINT        NULL,
    [created_at]             DATETIME      NULL,
    [updated_at]             DATETIME      NULL,
    [calendar_id]            BIGINT        NULL
);


GO

