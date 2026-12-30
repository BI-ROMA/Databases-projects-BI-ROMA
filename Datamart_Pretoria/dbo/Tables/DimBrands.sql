CREATE TABLE [dbo].[DimBrands] (
    [IdBrand]    SMALLINT      IDENTITY (0, 1) NOT NULL,
    [BrandCode]  VARCHAR (50)  NULL,
    [BrandName]  VARCHAR (100) NULL,
    [IsActive]   CHAR (1)      NULL,
    [CreateDate] DATETIME      NULL,
    [UpdateDate] DATETIME      NULL
);
GO

CREATE UNIQUE NONCLUSTERED INDEX [PK_DimBrands_BrandCode]
    ON [dbo].[DimBrands]([BrandCode] ASC);
GO

ALTER TABLE [dbo].[DimBrands]
    ADD CONSTRAINT [DF_DimBrands_CreateDate] DEFAULT (getdate()) FOR [CreateDate];
GO

ALTER TABLE [dbo].[DimBrands]
    ADD CONSTRAINT [DF_DimBrands_IsActive] DEFAULT ('I') FOR [IsActive];
GO

ALTER TABLE [dbo].[DimBrands]
    ADD CONSTRAINT [PK_DimBrands] PRIMARY KEY CLUSTERED ([IdBrand] ASC);
GO

ALTER TABLE [dbo].[DimBrands]
    ADD CONSTRAINT [CK_DimBrands_IsActive] CHECK ([IsActive] IS NOT NULL AND ([IsActive]='I' OR [IsActive]='A'));
GO

CREATE TRIGGER [dbo].[trg_DimBrands_log]
ON [dbo].[DimBrands]
AFTER UPDATE
AS
BEGIN
    SET NOCOUNT ON;

    -- Guarda el antes y el despues de las filas que realmente cambiaron. CreateDate y UpdateDate
    -- son fechas de Goal y no cuentan como cambio: si solo cambian ellas, no se registra nada.
    INSERT INTO dbo.DimXProcessLOG (RunId, TableName, RecordId, OldData, NewData, Changes)
    SELECT CONVERT(uniqueidentifier, SESSION_CONTEXT(N'RunId')),   -- NULL si no viene del SP
           'DimBrands', x.Id, x.OldData, x.NewData, c.Changes
    FROM (
        SELECT CONVERT(nvarchar(100), i.IdBrand) AS Id,
               (SELECT * FROM deleted  d WHERE d.IdBrand = i.IdBrand FOR JSON PATH, WITHOUT_ARRAY_WRAPPER, INCLUDE_NULL_VALUES) AS OldData,
               (SELECT * FROM inserted n WHERE n.IdBrand = i.IdBrand FOR JSON PATH, WITHOUT_ARRAY_WRAPPER, INCLUDE_NULL_VALUES) AS NewData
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
