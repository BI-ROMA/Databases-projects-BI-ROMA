CREATE TABLE [dbo].[DimBusinessType] (
    [IdBusinessType]       SMALLINT      IDENTITY (0, 1) NOT NULL,
    [BusinessTypeCode]     VARCHAR (20)  NOT NULL,
    [BusinessTypeName]     VARCHAR (100) NULL,
    [SubBusinessTypeCode]  VARCHAR (20)  NOT NULL,
    [SubBusinessTypeName]  VARCHAR (100) NULL,
    [SubBusinessTypeName2] VARCHAR (50)  NULL,
    [IsActive]             CHAR (1)      NULL,
    [CreateDate]           DATETIME      NULL,
    [UpdateDate]           DATETIME      NULL
);
GO

CREATE UNIQUE NONCLUSTERED INDEX [PK_DimBusinessType_BusinessTypeCode]
    ON [dbo].[DimBusinessType]([BusinessTypeCode] ASC, [SubBusinessTypeCode] ASC);
GO

ALTER TABLE [dbo].[DimBusinessType]
    ADD CONSTRAINT [DF_DimBusinessType_CreateDate] DEFAULT (getdate()) FOR [CreateDate];
GO

ALTER TABLE [dbo].[DimBusinessType]
    ADD CONSTRAINT [DF_DimBusinessType_IsActive] DEFAULT ('I') FOR [IsActive];
GO

ALTER TABLE [dbo].[DimBusinessType]
    ADD CONSTRAINT [PK_DimBusinessType] PRIMARY KEY CLUSTERED ([IdBusinessType] ASC);
GO

ALTER TABLE [dbo].[DimBusinessType]
    ADD CONSTRAINT [CK_DimBusinessType_IsActive] CHECK ([IsActive] IS NOT NULL AND ([IsActive]='I' OR [IsActive]='A'));
GO

CREATE TRIGGER [dbo].[trg_DimBusinessType_log]
ON [dbo].[DimBusinessType]
AFTER UPDATE
AS
BEGIN
    SET NOCOUNT ON;

    -- Guarda el antes y el despues de las filas que realmente cambiaron. CreateDate y UpdateDate
    -- son fechas de Goal y no cuentan como cambio: si solo cambian ellas, no se registra nada.
    INSERT INTO dbo.DimXProcessLOG (RunId, TableName, RecordId, OldData, NewData, Changes)
    SELECT CONVERT(uniqueidentifier, SESSION_CONTEXT(N'RunId')),   -- NULL si no viene del SP
           'DimBusinessType', x.Id, x.OldData, x.NewData, c.Changes
    FROM (
        SELECT CONVERT(nvarchar(100), i.IdBusinessType) AS Id,
               (SELECT * FROM deleted  d WHERE d.IdBusinessType = i.IdBusinessType FOR JSON PATH, WITHOUT_ARRAY_WRAPPER, INCLUDE_NULL_VALUES) AS OldData,
               (SELECT * FROM inserted n WHERE n.IdBusinessType = i.IdBusinessType FOR JSON PATH, WITHOUT_ARRAY_WRAPPER, INCLUDE_NULL_VALUES) AS NewData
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
