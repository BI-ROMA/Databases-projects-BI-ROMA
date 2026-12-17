CREATE TABLE [sap].[ITM1] (
    [_airbyte_raw_id]        VARCHAR (MAX)   NULL,
    [_airbyte_extracted_at]  BIGINT          NULL,
    [_airbyte_meta]          TEXT            NULL,
    [_airbyte_generation_id] BIGINT          NULL,
    [Price]                  DECIMAL (38, 8) NULL,
    [ItemCode]               VARCHAR (MAX)   NULL,
    [PriceList]              BIGINT          NULL,
    [base_cost]              DECIMAL (38, 8) NULL,
    [base_margin]            DECIMAL (38, 8) NULL,
    [current_margin]         DECIMAL (38, 8) NULL,
    [created_at]             DATETIME        NULL,
    [created_by]             VARCHAR (MAX)   NULL,
    [guard_name]             VARCHAR (MAX)   NULL,
    [updated_at]             DATETIME        NULL,
    [updated_by]             VARCHAR (MAX)   NULL,
    [price_changed_at]       DATETIME        NULL
);


GO

