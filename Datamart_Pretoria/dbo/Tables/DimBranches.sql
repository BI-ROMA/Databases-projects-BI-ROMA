CREATE TABLE [dbo].[DimBranches] (
    [IdBranch]   SMALLINT      IDENTITY (0, 1) NOT NULL,
    [BranchCode] VARCHAR (20)  NOT NULL,
    [BranchName] VARCHAR (100) NULL,
    [IsActive]   CHAR (1)      NULL,
    [IdWarehouse] SMALLINT     NULL,
    [CreateDate] DATETIME      NULL,
    [UpdateDate] DATETIME      NULL
);
GO

CREATE UNIQUE NONCLUSTERED INDEX [PK_DimBranches_BranchCode]
    ON [dbo].[DimBranches]([BranchCode] ASC);
GO

ALTER TABLE [dbo].[DimBranches]
    ADD CONSTRAINT [FK_DimBranches_DimWarehouses] FOREIGN KEY ([IdWarehouse]) REFERENCES [dbo].[DimWarehouses] ([IdWarehouse]);
GO

ALTER TABLE [dbo].[DimBranches]
    ADD CONSTRAINT [DF_DimBranches_CreateDate] DEFAULT (getdate()) FOR [CreateDate];
GO

ALTER TABLE [dbo].[DimBranches]
    ADD CONSTRAINT [DF_DimBranches_IsActive] DEFAULT ('I') FOR [IsActive];
GO

ALTER TABLE [dbo].[DimBranches]
    ADD CONSTRAINT [PK_DimBranches] PRIMARY KEY CLUSTERED ([IdBranch] ASC);
GO

ALTER TABLE [dbo].[DimBranches]
    ADD CONSTRAINT [CK_DimBranches_IsActive] CHECK ([IsActive] IS NOT NULL AND ([IsActive]='I' OR [IsActive]='A'));
GO

CREATE TRIGGER [dbo].[trg_DimBranches_log]
ON [dbo].[DimBranches]
AFTER UPDATE
AS
BEGIN
    SET NOCOUNT ON;

    -- Guarda el antes y el despues de las filas que realmente cambiaron. CreateDate y UpdateDate
    -- son fechas de Goal y no cuentan como cambio: si solo cambian ellas, no se registra nada.
    INSERT INTO dbo.DimXProcessLOG (RunId, TableName, RecordId, OldData, NewData, Changes)
    SELECT CONVERT(uniqueidentifier, SESSION_CONTEXT(N'RunId')),   -- NULL si no viene del SP
           'DimBranches', x.Id, x.OldData, x.NewData, c.Changes
    FROM (
        SELECT CONVERT(nvarchar(100), i.IdBranch) AS Id,
               (SELECT * FROM deleted  d WHERE d.IdBranch = i.IdBranch FOR JSON PATH, WITHOUT_ARRAY_WRAPPER, INCLUDE_NULL_VALUES) AS OldData,
               (SELECT * FROM inserted n WHERE n.IdBranch = i.IdBranch FOR JSON PATH, WITHOUT_ARRAY_WRAPPER, INCLUDE_NULL_VALUES) AS NewData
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
