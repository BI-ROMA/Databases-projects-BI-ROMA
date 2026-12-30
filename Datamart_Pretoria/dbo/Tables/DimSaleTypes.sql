CREATE TABLE [dbo].[DimSaleTypes] (
    [IdSaleType]   SMALLINT     NOT NULL,
    [SaleTypeCode] VARCHAR (20) NULL,
    [SaleType]     VARCHAR (20) NULL,
    [SaleComment]  VARCHAR (20) NULL
);
GO

CREATE UNIQUE NONCLUSTERED INDEX [PK_DimSaleTypes_SaleTypeCode]
    ON [dbo].[DimSaleTypes]([SaleTypeCode] ASC);
GO

ALTER TABLE [dbo].[DimSaleTypes]
    ADD CONSTRAINT [PK_DimSaleTypes] PRIMARY KEY CLUSTERED ([IdSaleType] ASC);
GO
