CREATE TABLE [dbo].[DimChannels] (
    [IdChannel]   SMALLINT      IDENTITY (0, 1) NOT NULL,
    [ChannelCode] VARCHAR (20)  NOT NULL,
    [ChannelName] VARCHAR (100) NULL,
    [IsActive]    CHAR (1)      NULL,
    [CreateDate]  DATETIME      NULL,
    [UpdateDate]  DATETIME      NULL
);
GO

CREATE UNIQUE NONCLUSTERED INDEX [PK_DimChannels_ChannelCode]
    ON [dbo].[DimChannels]([ChannelCode] ASC);
GO

ALTER TABLE [dbo].[DimChannels]
    ADD CONSTRAINT [DF_DimChannels_CreateDate] DEFAULT (getdate()) FOR [CreateDate];
GO

ALTER TABLE [dbo].[DimChannels]
    ADD CONSTRAINT [DF_DimChannels_IsActive] DEFAULT ('I') FOR [IsActive];
GO

ALTER TABLE [dbo].[DimChannels]
    ADD CONSTRAINT [PK_DimChannels] PRIMARY KEY CLUSTERED ([IdChannel] ASC);
GO

ALTER TABLE [dbo].[DimChannels]
    ADD CONSTRAINT [CK_DimChannels_IsActive] CHECK ([IsActive] IS NOT NULL AND ([IsActive]='I' OR [IsActive]='A'));
GO

CREATE TRIGGER [dbo].[trg_DimChannels_log]
ON [dbo].[DimChannels]
AFTER UPDATE
AS
BEGIN
    SET NOCOUNT ON;

    -- Guarda el antes y el despues de las filas que realmente cambiaron. CreateDate y UpdateDate
    -- son fechas de Goal y no cuentan como cambio: si solo cambian ellas, no se registra nada.
    INSERT INTO dbo.DimXProcessLOG (RunId, TableName, RecordId, OldData, NewData, Changes)
    SELECT CONVERT(uniqueidentifier, SESSION_CONTEXT(N'RunId')),   -- NULL si no viene del SP
           'DimChannels', x.Id, x.OldData, x.NewData, c.Changes
    FROM (
        SELECT CONVERT(nvarchar(100), i.IdChannel) AS Id,
               (SELECT * FROM deleted  d WHERE d.IdChannel = i.IdChannel FOR JSON PATH, WITHOUT_ARRAY_WRAPPER, INCLUDE_NULL_VALUES) AS OldData,
               (SELECT * FROM inserted n WHERE n.IdChannel = i.IdChannel FOR JSON PATH, WITHOUT_ARRAY_WRAPPER, INCLUDE_NULL_VALUES) AS NewData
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
