CREATE TABLE [sap].[OITM] (
    [_airbyte_raw_id]        VARCHAR (MAX)   NULL,
    [_airbyte_extracted_at]  BIGINT          NULL,
    [_airbyte_meta]          TEXT            NULL,
    [_airbyte_generation_id] BIGINT          NULL,
    [SWW]                    VARCHAR (MAX)   NULL,
    [AvgPrice]               DECIMAL (38, 8) NULL,
    [CardCode]               VARCHAR (MAX)   NULL,
    [FrgnName]               VARCHAR (MAX)   NULL,
    [ItemCode]               VARCHAR (MAX)   NULL,
    [ItemName]               VARCHAR (MAX)   NULL,
    [NumInBuy]               DECIMAL (38, 8) NULL,
    [SellItem]               VARCHAR (MAX)   NULL,
    [TreeType]               VARCHAR (MAX)   NULL,
    [validFor]               VARCHAR (MAX)   NULL,
    [InvntItem]              VARCHAR (MAX)   NULL,
    [NumInSale]              DECIMAL (38, 8) NULL,
    [frozenFor]              VARCHAR (MAX)   NULL,
    [BuyUnitMsr]             VARCHAR (MAX)   NULL,
    [CreateDate]             DATETIME        NULL,
    [ItmsGrpCod]             BIGINT          NULL,
    [PrchseItem]             VARCHAR (MAX)   NULL,
    [SalUnitMsr]             VARCHAR (MAX)   NULL,
    [U_BKS_MARCA]            VARCHAR (MAX)   NULL,
    [U_BKS_CTACONTABLE]      VARCHAR (MAX)   NULL
);


GO

