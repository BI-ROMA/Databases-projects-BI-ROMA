CREATE TABLE [goal].[product_warehouses] (
    [_airbyte_raw_id]        VARCHAR (MAX)   NULL,
    [_airbyte_extracted_at]  BIGINT          NULL,
    [_airbyte_meta]          TEXT            NULL,
    [_airbyte_generation_id] BIGINT          NULL,
    [id]                     BIGINT          NULL,
    [company_id]             BIGINT          NULL,
    [created_at]             DATETIME        NULL,
    [product_id]             BIGINT          NULL,
    [updated_at]             DATETIME        NULL,
    [warehouse_id]           BIGINT          NULL,
    [stock_on_hand]          DECIMAL (38, 8) NULL,
    [stock_reserved]         DECIMAL (38, 8) NULL,
    [stock_available]        DECIMAL (38, 8) NULL
);
GO

