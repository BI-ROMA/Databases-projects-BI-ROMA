CREATE TABLE [sap].[OCRD] (
    [_airbyte_raw_id]        VARCHAR (MAX)   NULL,
    [_airbyte_extracted_at]  BIGINT          NULL,
    [_airbyte_meta]          TEXT            NULL,
    [_airbyte_generation_id] BIGINT          NULL,
    [E_Mail]                 VARCHAR (MAX)   NULL,
    [Phone1]                 VARCHAR (MAX)   NULL,
    [Phone2]                 VARCHAR (MAX)   NULL,
    [Address]                VARCHAR (MAX)   NULL,
    [CardCode]               VARCHAR (MAX)   NULL,
    [CardName]               VARCHAR (MAX)   NULL,
    [CardType]               VARCHAR (MAX)   NULL,
    [Cellular]               VARCHAR (MAX)   NULL,
    [CardFName]              VARCHAR (MAX)   NULL,
    [GroupCode]              BIGINT          NULL,
    [ShipToDef]              VARCHAR (MAX)   NULL,
    [CreateDate]             DATETIME        NULL,
    [CreditLine]             DECIMAL (38, 8) NULL,
    [LicTradNum]             VARCHAR (MAX)   NULL,
    [MailAddres]             VARCHAR (MAX)   NULL
);


GO

