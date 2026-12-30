CREATE TABLE [goal].[products] (
    [_airbyte_raw_id]          VARCHAR (MAX)   NULL,
    [_airbyte_extracted_at]    BIGINT          NULL,
    [_airbyte_meta]            TEXT            NULL,
    [_airbyte_generation_id]   BIGINT          NULL,
    [code]                     VARCHAR (MAX)   NULL,
    [cost]                     DECIMAL (38, 8) NULL,
    [name]                     VARCHAR (MAX)   NULL,
    [unit]                     VARCHAR (MAX)   NULL,
    [price]                    DECIMAL (38, 8) NULL,
    [stock]                    DECIMAL (38, 8) NULL,
    [status]                   VARCHAR (MAX)   NULL,
    [weight]                   DECIMAL (38, 8) NULL,
    [brand_id]                 BIGINT          NULL,
    [created_at]               DATETIME        NULL,
    [updated_at]               DATETIME        NULL,
    [supplier_id]              BIGINT          NULL,
    [external_code]            VARCHAR (MAX)   NULL,
    [unit_measure_id]          BIGINT          NULL,
    [last_purchase_date]       DATE            NULL,
    [last_purchase_price]      DECIMAL (38, 8) NULL,
    [product_clasification_id] BIGINT          NULL,
    [id]                       BIGINT          NULL,
    [company_id]               BIGINT          NULL,
    [buy_product_factor]       DECIMAL (38, 8) NULL,
    [warehousing_factor]       DECIMAL (38, 8) NULL,
    [buy_product_measure]      VARCHAR (MAX)   NULL,
    [sell_product_factor]      DECIMAL (38, 8) NULL,
    [warehousing_measure]      VARCHAR (MAX)   NULL,
    [sell_product_measure]     VARCHAR (MAX)   NULL,
    [supplier_catalog_code]    VARCHAR (MAX)   NULL
);


GO

