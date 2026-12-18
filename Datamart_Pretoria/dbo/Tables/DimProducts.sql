CREATE TABLE [dbo].[DimProducts] (
    [IdProduct]           SMALLINT        IDENTITY (1, 1) NOT NULL,
    [ProductCode]         VARCHAR (20)    NOT NULL,
    [ProductName]         VARCHAR (250)   NULL,
    [ProductGroup]        VARCHAR (100)   NULL,
    [IdClassification]    SMALLINT        NOT NULL,
    [IdSupplier]          SMALLINT        NOT NULL,
    [IdBrand]             SMALLINT        NULL,
    [CreateDate]          DATETIME        NULL,
    [UpdateDate]          DATETIME        NULL,
    [Code_Brand]          VARCHAR (100)   NULL,
    [Name_Brand]          VARCHAR (100)   NULL,
    [Promotion]           CHAR (1)        NULL,
    [UnitMax]             CHAR (3)        NULL,
    [Pieces]              INT             NULL,
    [UnitMin]             CHAR (3)        NULL,
    [AvgCost]             DECIMAL (18, 4) NULL,
    [WholePrice]          DECIMAL (18, 4) NULL,
    [RetailPrice]         DECIMAL (18, 4) NULL,
    [Weight]              DECIMAL (18, 6) NULL,
    [UME]                 DECIMAL (18, 6) NOT NULL,
    [TreeType]            CHAR (1)        NULL,
    [InventoryItem]       CHAR (1)        NULL,
    [WholeMarginPercent]  DECIMAL (18, 2) NULL,
    [RetailMarginPercent] DECIMAL (18, 2) NULL,
    [ProductCodeX]        VARCHAR (250)   NULL,
    [IsActive]            CHAR (1)        NULL,
    [IsAnalyzed]          CHAR (1)        NULL,
    [CommercialClass]     VARCHAR (100)   NULL
);
GO

CREATE UNIQUE NONCLUSTERED INDEX [PK_DimProducts_ProductCode]
    ON [dbo].[DimProducts]([ProductCode] ASC);
GO

ALTER TABLE [dbo].[DimProducts]
    ADD CONSTRAINT [FK_DimProducts_DimSuppliers] FOREIGN KEY ([IdSupplier]) REFERENCES [dbo].[DimSuppliers] ([IdSupplier]);
GO

ALTER TABLE [dbo].[DimProducts]
    ADD CONSTRAINT [FK_DimProducts_DimClassifications] FOREIGN KEY ([IdClassification]) REFERENCES [dbo].[DimClassifications] ([IdClassification]);
GO

ALTER TABLE [dbo].[DimProducts]
    ADD CONSTRAINT [DF_DimProducts_CreateDate] DEFAULT (getdate()) FOR [CreateDate];
GO

ALTER TABLE [dbo].[DimProducts]
    ADD CONSTRAINT [DF_DimProducts_Weight] DEFAULT ((0)) FOR [Weight];
GO

ALTER TABLE [dbo].[DimProducts]
    ADD CONSTRAINT [DF_DimProducts_UME] DEFAULT ((0)) FOR [UME];
GO

ALTER TABLE [dbo].[DimProducts]
    ADD CONSTRAINT [DF_DimProducts_IsActive] DEFAULT ('I') FOR [IsActive];
GO

ALTER TABLE [dbo].[DimProducts]
    ADD CONSTRAINT [PK_DimProducts] PRIMARY KEY CLUSTERED ([IdProduct] ASC);
GO


CREATE   TRIGGER [dbo].[trg_DimProducts_updateDate]
ON [dbo].[DimProducts]
AFTER UPDATE
AS
BEGIN
    SET NOCOUNT ON;
    IF UPDATE(UpdateDate) RETURN;   -- evita que el trigger se dispare a sí mismo

    DECLARE @chg TABLE (IdProduct int PRIMARY KEY);   -- filas que realmente cambiaron

    -------- LOG: antes/después de las filas que realmente cambiaron --------
    INSERT INTO dbo.DimXProcessLOG (RunId, TableName, RecordId, OldData, NewData, Changes)
    OUTPUT CONVERT(int, inserted.RecordId) INTO @chg (IdProduct)
    SELECT CONVERT(uniqueidentifier, SESSION_CONTEXT(N'RunId')),   -- NULL si no viene del SP
           'DimProducts', x.Id, x.OldData, x.NewData, c.Changes
    FROM (
        SELECT CONVERT(nvarchar(100), i.IdProduct) AS Id,
               (SELECT * FROM deleted  d WHERE d.IdProduct = i.IdProduct FOR JSON PATH, WITHOUT_ARRAY_WRAPPER, INCLUDE_NULL_VALUES) AS OldData,
               (SELECT * FROM inserted n WHERE n.IdProduct = i.IdProduct FOR JSON PATH, WITHOUT_ARRAY_WRAPPER, INCLUDE_NULL_VALUES) AS NewData
        FROM inserted i
    ) x
    CROSS APPLY (   -- solo los campos que cambiaron: "Campo: antes -> despues | ..."
        SELECT STRING_AGG(CONCAT(a.[key], ': ', ISNULL(a.[value], 'NULL'), ' -> ', ISNULL(n.[value], 'NULL')), ' | ')
        FROM OPENJSON(x.OldData) a
        INNER JOIN OPENJSON(x.NewData) n ON n.[key] = a.[key]
        WHERE NOT EXISTS (SELECT a.[value] INTERSECT SELECT n.[value])
    ) c (Changes)
    WHERE x.OldData <> x.NewData;
    --------------------------------------------------------------------------

    UPDATE t
    SET t.UpdateDate = SYSDATETIME()
    FROM dbo.DimProducts AS t
    INNER JOIN @chg AS c ON t.IdProduct = c.IdProduct;   -- solo lo que cambió
END;
GO

