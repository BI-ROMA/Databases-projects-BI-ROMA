CREATE TABLE [sap].[gProc_product_measures] (
    [_airbyte_raw_id]        VARCHAR (MAX)   NULL,
    [_airbyte_extracted_at]  BIGINT          NULL,
    [_airbyte_meta]          TEXT            NULL,
    [_airbyte_generation_id] BIGINT          NULL,
    [id]                     BIGINT          NULL,
    [ume]                    DECIMAL (38, 8) NULL,
    [width]                  DECIMAL (38, 8) NULL,
    [height]                 DECIMAL (38, 8) NULL,
    [length]                 DECIMAL (38, 8) NULL,
    [volume]                 DECIMAL (38, 8) NULL,
    [weight]                 DECIMAL (38, 8) NULL,
    [barcode]                VARCHAR (MAX)   NULL,
    [itemcode]               VARCHAR (MAX)   NULL,
    [ume_unit]               VARCHAR (MAX)   NULL,
    [netweight]              DECIMAL (38, 8) NULL,
    [created_at]             DATETIME        NULL,
    [created_by]             VARCHAR (MAX)   NULL,
    [guard_name]             VARCHAR (MAX)   NULL,
    [updated_at]             DATETIME        NULL,
    [updated_by]             VARCHAR (MAX)   NULL,
    [volume_unit]            VARCHAR (MAX)   NULL,
    [weight_unit]            VARCHAR (MAX)   NULL,
    [storage_unit]           VARCHAR (MAX)   NULL,
    [dimension_unit]         VARCHAR (MAX)   NULL,
    [netweight_unit]         VARCHAR (MAX)   NULL,
    [storage_factor]         DECIMAL (38, 8) NULL,
    [volumetric_factor]      DECIMAL (38, 8) NULL
);


GO

