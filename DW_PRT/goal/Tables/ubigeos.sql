CREATE TABLE [goal].[ubigeos] (
    [_airbyte_raw_id]        VARCHAR (MAX) NULL,
    [_airbyte_extracted_at]  BIGINT        NULL,
    [_airbyte_meta]          TEXT          NULL,
    [_airbyte_generation_id] BIGINT        NULL,
    [id]                     BIGINT        NULL,
    [code]                   VARCHAR (MAX) NULL,
    [name]                   VARCHAR (MAX) NULL,
    [type]                   VARCHAR (MAX) NULL,
    [status]                 VARCHAR (MAX) NULL,
    [parent_id]              BIGINT        NULL,
    [created_at]             DATETIME      NULL,
    [is_capital]             VARCHAR (MAX) NULL,
    [updated_at]             DATETIME      NULL,
    [parent_code]            VARCHAR (MAX) NULL,
    [district_code]          VARCHAR (MAX) NULL,
    [district_name]          VARCHAR (MAX) NULL,
    [province_code]          VARCHAR (MAX) NULL,
    [province_name]          VARCHAR (MAX) NULL,
    [departament_code]       VARCHAR (MAX) NULL,
    [departament_name]       VARCHAR (MAX) NULL
);


GO

