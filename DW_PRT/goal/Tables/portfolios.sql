CREATE TABLE [goal].[portfolios] (
    [_airbyte_raw_id]        VARCHAR (MAX) NULL,
    [_airbyte_extracted_at]  BIGINT        NULL,
    [_airbyte_meta]          TEXT          NULL,
    [_airbyte_generation_id] BIGINT        NULL,
    [id]                     BIGINT        NULL,
    [code]                   VARCHAR (MAX) NULL,
    [status]                 VARCHAR (MAX) NULL,
    [seller_id]              BIGINT        NULL,
    [company_id]             BIGINT        NULL,
    [created_at]             DATETIME      NULL,
    [updated_at]             DATETIME      NULL,
    [territory_id]           BIGINT        NULL,
    [sales_team_id]          BIGINT        NULL,
    [customer_channel_id]    BIGINT        NULL,
    [sales_team_group_id]    BIGINT        NULL
);


GO

