CREATE TABLE [dbo].[DimSellers] (
    [IdSeller]        SMALLINT      IDENTITY (0, 1) NOT NULL,
    [SellerCode]      INT           NOT NULL,
    [SellerName]      VARCHAR (120) NULL,
    [SellerNameShort] VARCHAR (50)  NULL,
    [SellerLogin]     VARCHAR (100) NULL,
    [Email]           VARCHAR (150) NULL,
    [IdIDType]        SMALLINT      NOT NULL,
    [IDNumber]        VARCHAR (50)  NULL,
    [IsActive]        CHAR (1)      NULL,
    [CreateDate]      DATETIME      NULL,
    [UpdateDate]      DATETIME      NULL
);
GO

CREATE UNIQUE NONCLUSTERED INDEX [PK_DimSellers_SellerCode]
    ON [dbo].[DimSellers]([SellerCode] ASC);
GO

ALTER TABLE [dbo].[DimSellers]
    ADD CONSTRAINT [FK_DimSellers_DimIDTypes] FOREIGN KEY ([IdIDType]) REFERENCES [dbo].[DimIDTypes] ([IdIDType]);
GO

ALTER TABLE [dbo].[DimSellers]
    ADD CONSTRAINT [DF_DimSellers_IdIDType] DEFAULT ((0)) FOR [IdIDType];
GO

ALTER TABLE [dbo].[DimSellers]
    ADD CONSTRAINT [DF_DimSellers_CreateDate] DEFAULT (getdate()) FOR [CreateDate];
GO

ALTER TABLE [dbo].[DimSellers]
    ADD CONSTRAINT [DF_DimSellers_IsActive] DEFAULT ('I') FOR [IsActive];
GO

ALTER TABLE [dbo].[DimSellers]
    ADD CONSTRAINT [PK_DimSellers] PRIMARY KEY CLUSTERED ([IdSeller] ASC);
GO

ALTER TABLE [dbo].[DimSellers]
    ADD CONSTRAINT [CK_DimSellers_IsActive] CHECK ([IsActive] IS NOT NULL AND ([IsActive]='I' OR [IsActive]='A'));
GO

CREATE TRIGGER [dbo].[trg_DimSellers_log]
ON [dbo].[DimSellers]
AFTER UPDATE
AS
BEGIN
    SET NOCOUNT ON;

    -- Guarda el antes y el despues de las filas que realmente cambiaron. CreateDate y UpdateDate
    -- son fechas de Goal y no cuentan como cambio: si solo cambian ellas, no se registra nada.
    INSERT INTO dbo.DimXProcessLOG (RunId, TableName, RecordId, OldData, NewData, Changes)
    SELECT CONVERT(uniqueidentifier, SESSION_CONTEXT(N'RunId')),   -- NULL si no viene del SP
           'DimSellers', x.Id, x.OldData, x.NewData, c.Changes
    FROM (
        SELECT CONVERT(nvarchar(100), i.IdSeller) AS Id,
               (SELECT * FROM deleted  d WHERE d.IdSeller = i.IdSeller FOR JSON PATH, WITHOUT_ARRAY_WRAPPER, INCLUDE_NULL_VALUES) AS OldData,
               (SELECT * FROM inserted n WHERE n.IdSeller = i.IdSeller FOR JSON PATH, WITHOUT_ARRAY_WRAPPER, INCLUDE_NULL_VALUES) AS NewData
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
