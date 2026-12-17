CREATE TABLE [sap].[v_INV1] (
    [_airbyte_raw_id]        VARCHAR (MAX)   NULL,
    [_airbyte_extracted_at]  BIGINT          NULL,
    [_airbyte_meta]          TEXT            NULL,
    [_airbyte_generation_id] BIGINT          NULL,
    [Price]                  DECIMAL (38, 8) NULL,
    [GTotal]                 DECIMAL (38, 8) NULL,
    [LineNum]                BIGINT          NULL,
    [WhsCode]                VARCHAR (MAX)   NULL,
    [unitMsr]                VARCHAR (MAX)   NULL,
    [BaseType]               BIGINT          NULL,
    [DocEntry]               BIGINT          NULL,
    [ItemCode]               VARCHAR (MAX)   NULL,
    [Quantity]               DECIMAL (38, 8) NULL,
    [VatPrcnt]               DECIMAL (38, 8) NULL,
    [BaseEntry]              BIGINT          NULL,
    [DiscPrcnt]              DECIMAL (38, 8) NULL,
    [LineTotal]              DECIMAL (38, 8) NULL,
    [NumPerMsr]              DECIMAL (38, 8) NULL,
    [Dscription]             VARCHAR (MAX)   NULL,
    [PriceBefDi]             DECIMAL (38, 8) NULL,
    [U_BKS_Boni]             VARCHAR (MAX)   NULL,
    [U_BKS_CodProm]          VARCHAR (MAX)   NULL
);


GO

