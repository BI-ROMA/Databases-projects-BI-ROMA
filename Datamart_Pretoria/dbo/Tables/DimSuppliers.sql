CREATE TABLE [dbo].[DimSuppliers] (
    [IdSupplier]    SMALLINT      IDENTITY (0, 1) NOT NULL,
    [SupplierCode]  VARCHAR (50)  NULL,
    [SupplierName]  VARCHAR (200) NULL,
    [SupplierLogin] VARCHAR (50)  NULL,
    [CreateDate]    DATETIME      NULL,
    [UpdateDate]    DATETIME      NULL,
    [Segment]       CHAR (1)      NULL,
    [IsActive]      CHAR (1)      NULL
);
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


CREATE   TRIGGER [dbo].[trg_DimSuppliers_updateDate]
ON [dbo].[DimSuppliers]
AFTER UPDATE
AS
BEGIN
    SET NOCOUNT ON;
    IF UPDATE(UpdateDate) RETURN;   -- evita que el trigger se dispare a sí mismo

    DECLARE @chg TABLE (IdSupplier int PRIMARY KEY);   -- filas que realmente cambiaron

    -------- LOG: antes/después de las filas que realmente cambiaron --------
    INSERT INTO dbo.DimXProcessLOG (RunId, TableName, RecordId, OldData, NewData, Changes)
    OUTPUT CONVERT(int, inserted.RecordId) INTO @chg (IdSupplier)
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
        WHERE NOT EXISTS (SELECT a.[value] INTERSECT SELECT n.[value])
    ) c (Changes)
    WHERE x.OldData <> x.NewData;
    --------------------------------------------------------------------------

    UPDATE t
    SET t.UpdateDate = SYSDATETIME()
    FROM dbo.DimSuppliers AS t
    INNER JOIN @chg AS c ON t.IdSupplier = c.IdSupplier;   -- solo lo que cambió
END;
GO

