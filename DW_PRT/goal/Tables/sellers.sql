CREATE TABLE [goal].[sellers] (
    [_airbyte_raw_id]        VARCHAR (MAX) NULL,
    [_airbyte_extracted_at]  BIGINT        NULL,
    [_airbyte_meta]          TEXT          NULL,
    [_airbyte_generation_id] BIGINT        NULL,
    [id]                     BIGINT        NULL,
    [name]                   VARCHAR (MAX) NULL,
    [email]                  VARCHAR (MAX) NULL,
    [mobile]                 VARCHAR (MAX) NULL,
    [status]                 VARCHAR (MAX) NULL,
    [username]               VARCHAR (MAX) NULL,
    [company_id]             BIGINT        NULL,
    [created_at]             DATETIME      NULL,
    [updated_at]             DATETIME      NULL,
    [sales_team_id]          BIGINT        NULL,
    [sales_team_group_id]    BIGINT        NULL,
    [employee_position_id]   BIGINT        NULL
);


GO

