CREATE TABLE [sap].[gProc_vw_promo_instances_bon] (
    [_airbyte_raw_id]        VARCHAR (MAX)   NULL,
    [_airbyte_extracted_at]  BIGINT          NULL,
    [_airbyte_meta]          TEXT            NULL,
    [_airbyte_generation_id] BIGINT          NULL,
    [Price]                  DECIMAL (38, 8) NULL,
    [Promo]                  DECIMAL (38, 8) NULL,
    [Ordered]                BIGINT          NULL,
    [PromoId]                BIGINT          NULL,
    [WhsCode]                VARCHAR (MAX)   NULL,
    [Assigned]               DECIMAL (38, 8) NULL,
    [BoniType]               VARCHAR (MAX)   NULL,
    [ItemCode]               VARCHAR (MAX)   NULL,
    [BoniValue]              DECIMAL (38, 8) NULL,
    [DiscPrcnt]              DECIMAL (38, 8) NULL,
    [PriceBefDi]             DECIMAL (38, 8) NULL,
    [VatPercent]             DECIMAL (38, 8) NULL,
    [OrderedValue]           DECIMAL (38, 8) NULL,
    [DocEntry]               BIGINT          NULL,
    [InstanceId]             BIGINT          NULL
);


GO

