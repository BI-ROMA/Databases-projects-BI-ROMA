CREATE TABLE [goal].[sales_team_groups] (
    [_airbyte_raw_id]        VARCHAR (MAX) NULL,
    [_airbyte_extracted_at]  BIGINT        NULL,
    [_airbyte_meta]          TEXT          NULL,
    [_airbyte_generation_id] BIGINT        NULL,
    [id]                     BIGINT        NULL,
    [code]                   VARCHAR (MAX) NULL,
    [name]                   VARCHAR (MAX) NULL,
    [status]                 VARCHAR (MAX) NULL,
    [branch_id]              BIGINT        NULL,
    [company_id]             BIGINT        NULL,
    [created_at]             DATETIME      NULL,
    [updated_at]             DATETIME      NULL,
    [territory_id]           BIGINT        NULL,
    [sales_team_id]          BIGINT        NULL,
    [auto_confirm_orders]    VARCHAR (MAX) NULL,
    [supervisor_id]          BIGINT        NULL
);


GO

