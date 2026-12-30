CREATE TABLE [dbo].[DimSalesHeads] (
    [IdSalesHead]        SMALLINT      IDENTITY (0, 1) NOT NULL,
    [SalesHeadCode]      VARCHAR (20)  NOT NULL,
    [SalesHeadName]      VARCHAR (120) NULL,
    [SalesHeadNameShort] VARCHAR (50)  NULL,
    [SalesHeadLogin]     VARCHAR (100) NULL,
    [IdIDType]           SMALLINT      NOT NULL,
    [IDNumber]           VARCHAR (50)  NULL,
    [Phone]              VARCHAR (50)  NULL,
    [Email]              VARCHAR (150) NULL,
    [IsActive]           CHAR (1)      NULL,
    [CreateDate]         DATETIME      NULL,
    [UpdateDate]         DATETIME      NULL
);
GO

CREATE UNIQUE NONCLUSTERED INDEX [PK_DimSalesHeads_SalesHeadCode]
    ON [dbo].[DimSalesHeads]([SalesHeadCode] ASC);
GO

ALTER TABLE [dbo].[DimSalesHeads]
    ADD CONSTRAINT [FK_DimSalesHeads_DimIDTypes] FOREIGN KEY ([IdIDType]) REFERENCES [dbo].[DimIDTypes] ([IdIDType]);
GO

ALTER TABLE [dbo].[DimSalesHeads]
    ADD CONSTRAINT [DF_DimSalesHeads_IdIDType] DEFAULT ((0)) FOR [IdIDType];
GO

ALTER TABLE [dbo].[DimSalesHeads]
    ADD CONSTRAINT [DF_DimSalesHeads_CreateDate] DEFAULT (getdate()) FOR [CreateDate];
GO

ALTER TABLE [dbo].[DimSalesHeads]
    ADD CONSTRAINT [DF_DimSalesHeads_IsActive] DEFAULT ('A') FOR [IsActive];
GO

ALTER TABLE [dbo].[DimSalesHeads]
    ADD CONSTRAINT [PK_DimSalesHeads] PRIMARY KEY CLUSTERED ([IdSalesHead] ASC);
GO

ALTER TABLE [dbo].[DimSalesHeads]
    ADD CONSTRAINT [CK_DimSalesHeads_IsActive] CHECK ([IsActive] IS NOT NULL AND ([IsActive]='I' OR [IsActive]='A'));
GO

CREATE TRIGGER [dbo].[trg_DimSalesHeads_log]
ON [dbo].[DimSalesHeads]
AFTER UPDATE
AS
BEGIN
    SET NOCOUNT ON;

    -- Tabla que se llena a mano: guarda el antes y el despues de las filas que realmente cambiaron
    -- y les pone UpdateDate. CreateDate y UpdateDate no cuentan como cambio. Los triggers
    -- recursivos estan apagados en la base, asi que el UPDATE de abajo no vuelve a disparar este.
    DECLARE @Changed TABLE (Id smallint PRIMARY KEY, OldData nvarchar(max), NewData nvarchar(max), Changes nvarchar(max));

    INSERT INTO @Changed (Id, OldData, NewData, Changes)
    SELECT x.Id, x.OldData, x.NewData, c.Changes
    FROM (
        SELECT i.IdSalesHead AS Id,
               (SELECT * FROM deleted  d WHERE d.IdSalesHead = i.IdSalesHead FOR JSON PATH, WITHOUT_ARRAY_WRAPPER, INCLUDE_NULL_VALUES) AS OldData,
               (SELECT * FROM inserted n WHERE n.IdSalesHead = i.IdSalesHead FOR JSON PATH, WITHOUT_ARRAY_WRAPPER, INCLUDE_NULL_VALUES) AS NewData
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

    INSERT INTO dbo.DimXProcessLOG (RunId, TableName, RecordId, OldData, NewData, Changes)
    SELECT CONVERT(uniqueidentifier, SESSION_CONTEXT(N'RunId')),   -- NULL si no viene de un SP
           'DimSalesHeads', CONVERT(nvarchar(100), Id), OldData, NewData, Changes
    FROM @Changed;

    UPDATE t
        SET t.UpdateDate = GETDATE()
    FROM dbo.DimSalesHeads t
    INNER JOIN @Changed c ON c.Id = t.IdSalesHead;
END;
GO
