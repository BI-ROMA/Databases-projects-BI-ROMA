CREATE TABLE [dbo].[DimProducts] (
    [IdProduct]           SMALLINT        IDENTITY (1, 1) NOT NULL,
    [ProductCode]         VARCHAR (20)    NOT NULL,
    [ProductName]         VARCHAR (250)   NULL,
    [ProductContent]      VARCHAR (30)    NULL,
    [IdClassification]    SMALLINT        NOT NULL,
    [IdSupplier]          SMALLINT        NOT NULL,
    [IdBrand]             SMALLINT        NULL,
    [Promotion]           CHAR (1)        NULL,
    [IdUnitMax]           SMALLINT        NOT NULL,
    [Pieces]              INT             NULL,
    [IdUnitMin]           SMALLINT        NOT NULL,
    [AvgCost]             DECIMAL (18, 4) NULL,
    [WholePrice]          DECIMAL (18, 4) NULL,
    [RetailPrice]         DECIMAL (18, 4) NULL,
    [Weight]              DECIMAL (18, 6) NULL,
    [WholeMarginPercent]  DECIMAL (18, 2) NULL,
    [RetailMarginPercent] DECIMAL (18, 2) NULL,
    [ProductCodeX]        VARCHAR (250)   NULL,
    [IsActive]            CHAR (1)        NULL,
    [CreateDate]          DATETIME        NULL,
    [UpdateDate]          DATETIME        NULL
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
    ADD CONSTRAINT [FK_DimProducts_DimBrands] FOREIGN KEY ([IdBrand]) REFERENCES [dbo].[DimBrands] ([IdBrand]);
GO

ALTER TABLE [dbo].[DimProducts]
    ADD CONSTRAINT [FK_DimProducts_DimUnits_Max] FOREIGN KEY ([IdUnitMax]) REFERENCES [dbo].[DimUnits] ([IdUnit]);
GO

ALTER TABLE [dbo].[DimProducts]
    ADD CONSTRAINT [FK_DimProducts_DimUnits_Min] FOREIGN KEY ([IdUnitMin]) REFERENCES [dbo].[DimUnits] ([IdUnit]);
GO

ALTER TABLE [dbo].[DimProducts]
    ADD CONSTRAINT [DF_DimProducts_IdUnitMax] DEFAULT ((0)) FOR [IdUnitMax];
GO

ALTER TABLE [dbo].[DimProducts]
    ADD CONSTRAINT [DF_DimProducts_IdUnitMin] DEFAULT ((0)) FOR [IdUnitMin];
GO

ALTER TABLE [dbo].[DimProducts]
    ADD CONSTRAINT [DF_DimProducts_CreateDate] DEFAULT (getdate()) FOR [CreateDate];
GO

ALTER TABLE [dbo].[DimProducts]
    ADD CONSTRAINT [DF_DimProducts_Weight] DEFAULT ((0)) FOR [Weight];
GO

ALTER TABLE [dbo].[DimProducts]
    ADD CONSTRAINT [DF_DimProducts_IsActive] DEFAULT ('I') FOR [IsActive];
GO

ALTER TABLE [dbo].[DimProducts]
    ADD CONSTRAINT [PK_DimProducts] PRIMARY KEY CLUSTERED ([IdProduct] ASC);
GO

ALTER TABLE [dbo].[DimProducts]
    ADD CONSTRAINT [CK_DimProducts_IsActive] CHECK ([IsActive] IS NOT NULL AND ([IsActive]='I' OR [IsActive]='A'));
GO

CREATE TRIGGER [dbo].[trg_DimProducts_log]
ON [dbo].[DimProducts]
AFTER UPDATE
AS
BEGIN
    SET NOCOUNT ON;

    -- Guarda el antes y el despues de las filas que realmente cambiaron. CreateDate y UpdateDate
    -- son fechas de Goal y no cuentan como cambio: si solo cambian ellas, no se registra nada.
    INSERT INTO dbo.DimXProcessLOG (RunId, TableName, RecordId, OldData, NewData, Changes)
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
        WHERE a.[key] NOT IN ('CreateDate', 'UpdateDate')
          AND NOT EXISTS (SELECT a.[value] INTERSECT SELECT n.[value])
    ) c (Changes)
    WHERE c.Changes IS NOT NULL;
END;
GO
