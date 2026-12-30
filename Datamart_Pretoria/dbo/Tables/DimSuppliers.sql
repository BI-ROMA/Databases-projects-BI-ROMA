CREATE TABLE [dbo].[DimSuppliers] (
    [IdSupplier]        SMALLINT      IDENTITY (0, 1) NOT NULL,
    [SupplierCode]      VARCHAR (50)  NULL,
    [SupplierName]      VARCHAR (200) NULL,
    [SupplierNameShort] VARCHAR (100) NULL,
    [SupplierLogin]     VARCHAR (50)  NULL,
    [IsActive]          CHAR (1)      NULL,
    [CreateDate]        DATETIME      NULL,
    [UpdateDate]        DATETIME      NULL
);
GO

CREATE UNIQUE NONCLUSTERED INDEX [PK_DimSuppliers_SupplierCode]
    ON [dbo].[DimSuppliers]([SupplierCode] ASC);
GO

ALTER TABLE [dbo].[DimSuppliers]
    ADD CONSTRAINT [DF_DimSuppliers_SupplierLogin] DEFAULT ('-') FOR [SupplierLogin];
GO

ALTER TABLE [dbo].[DimSuppliers]
    ADD CONSTRAINT [DF_DimSuppliers_CreateDate] DEFAULT (getdate()) FOR [CreateDate];
GO

ALTER TABLE [dbo].[DimSuppliers]
    ADD CONSTRAINT [DF_DimSuppliers_IsActive] DEFAULT ('I') FOR [IsActive];
GO

ALTER TABLE [dbo].[DimSuppliers]
    ADD CONSTRAINT [PK_DimSuppliers] PRIMARY KEY CLUSTERED ([IdSupplier] ASC);
GO

ALTER TABLE [dbo].[DimSuppliers]
    ADD CONSTRAINT [CK_DimSuppliers_IsActive] CHECK ([IsActive] IS NOT NULL AND ([IsActive]='I' OR [IsActive]='A'));
GO

CREATE TRIGGER [dbo].[trg_DimSuppliers_log]
ON [dbo].[DimSuppliers]
AFTER UPDATE
AS
BEGIN
    SET NOCOUNT ON;

    -- Guarda el antes y el despues de las filas que realmente cambiaron. CreateDate y UpdateDate
    -- son fechas de Goal y no cuentan como cambio: si solo cambian ellas, no se registra nada.
    INSERT INTO dbo.DimXProcessLOG (RunId, TableName, RecordId, OldData, NewData, Changes)
    SELECT CONVERT(uniqueidentifier, SESSION_CONTEXT(N'RunId')),   -- NULL si no viene del SP
           'DimSuppliers', x.Id, x.OldData, x.NewData, c.Changes
    FROM (
        SELECT CONVERT(nvarchar(100), i.IdSupplier) AS Id,
               (SELECT * FROM deleted  d WHERE d.IdSupplier = i.IdSupplier FOR JSON PATH, WITHOUT_ARRAY_WRAPPER, INCLUDE_NULL_VALUES) AS OldData,
               (SELECT * FROM inserted n WHERE n.IdSupplier = i.IdSupplier FOR JSON PATH, WITHOUT_ARRAY_WRAPPER, INCLUDE_NULL_VALUES) AS NewData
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
