CREATE TABLE [goal].[promotions] (
    [_airbyte_raw_id]                  VARCHAR (MAX)   NULL,
    [_airbyte_extracted_at]            BIGINT          NULL,
    [_airbyte_meta]                    TEXT            NULL,
    [_airbyte_generation_id]           BIGINT          NULL,
    [id]                               BIGINT          NULL,
    [name]                             VARCHAR (MAX)   NULL,
    [source]                           VARCHAR (MAX)   NULL,
    [status]                           VARCHAR (MAX)   NULL,
    [end_date]                         DATE            NULL,
    [company_id]                       BIGINT          NULL,
    [promo_type]                       VARCHAR (MAX)   NULL,
    [start_date]                       DATE            NULL,
    [supplier_id]                      BIGINT          NULL,
    [promo_factor]                     VARCHAR (MAX)   NULL,
    [promo_status]                     VARCHAR (MAX)   NULL,
    [discount_percent]                 DECIMAL (38, 8) NULL,
    [promo_bonification_type]          VARCHAR (MAX)   NULL,
    [promo_bonification_discount_type] VARCHAR (MAX)   NULL,
    [promotion_number]                 VARCHAR (MAX)   NULL,
    [uuid]                             VARCHAR (MAX)   NULL
);
GO
