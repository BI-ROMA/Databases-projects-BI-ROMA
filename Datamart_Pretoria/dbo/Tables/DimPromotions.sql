CREATE TABLE [dbo].[DimPromotions] (
    [IdPromotion]        INT             IDENTITY (0, 1) NOT NULL,
    [PromotionCode]      VARCHAR (50)    NOT NULL,
    [PromotionName]      VARCHAR (150)   NULL,
    [PromotionType]      VARCHAR (20)    NULL,
    [PromotionCondition] VARCHAR (20)    NULL,
    [PromotionScale]     VARCHAR (20)    NULL,
    [DiscountPercent]    DECIMAL (18, 2) NULL,
    [StartDate]          DATE            NULL,
    [EndDate]            DATE            NULL,
    [IdSupplier]         SMALLINT        NOT NULL,
    [PromotionStatus]    VARCHAR (20)    NULL,
    [IsActive]           CHAR (1)        NULL,
    [CreateDate]         DATETIME        NULL,
    [UpdateDate]         DATETIME        NULL
);
GO

CREATE UNIQUE NONCLUSTERED INDEX [PK_DimPromotions_PromotionCode]
    ON [dbo].[DimPromotions]([PromotionCode] ASC);
GO

ALTER TABLE [dbo].[DimPromotions]
    ADD CONSTRAINT [DF_DimPromotions_IdSupplier] DEFAULT ((0)) FOR [IdSupplier];
GO

ALTER TABLE [dbo].[DimPromotions]
    ADD CONSTRAINT [DF_DimPromotions_CreateDate] DEFAULT (getdate()) FOR [CreateDate];
GO

ALTER TABLE [dbo].[DimPromotions]
    ADD CONSTRAINT [PK_DimPromotions] PRIMARY KEY CLUSTERED ([IdPromotion] ASC);
GO

ALTER TABLE [dbo].[DimPromotions]
    ADD CONSTRAINT [CK_DimPromotions_IsActive] CHECK ([IsActive] IS NOT NULL AND ([IsActive]='I' OR [IsActive]='A'));
GO

ALTER TABLE [dbo].[DimPromotions]
    ADD CONSTRAINT [FK_DimPromotions_DimSuppliers] FOREIGN KEY ([IdSupplier]) REFERENCES [dbo].[DimSuppliers] ([IdSupplier]);
GO

CREATE TRIGGER [dbo].[trg_DimPromotions_log]
ON [dbo].[DimPromotions]
AFTER UPDATE
AS
BEGIN
    SET NOCOUNT ON;

    -- Goal no trae fechas de las promociones: guarda el antes y el despues de las filas que realmente
    -- cambiaron y les pone UpdateDate. CreateDate y UpdateDate no cuentan como cambio. Los triggers
    -- recursivos estan apagados en la base, asi que el UPDATE de abajo no vuelve a disparar este.
    DECLARE @Changed TABLE (Id int PRIMARY KEY, OldData nvarchar(max), NewData nvarchar(max), Changes nvarchar(max));

    INSERT INTO @Changed (Id, OldData, NewData, Changes)
    SELECT x.Id, x.OldData, x.NewData, c.Changes
    FROM (
        SELECT i.IdPromotion AS Id,
               (SELECT * FROM deleted  d WHERE d.IdPromotion = i.IdPromotion FOR JSON PATH, WITHOUT_ARRAY_WRAPPER, INCLUDE_NULL_VALUES) AS OldData,
               (SELECT * FROM inserted n WHERE n.IdPromotion = i.IdPromotion FOR JSON PATH, WITHOUT_ARRAY_WRAPPER, INCLUDE_NULL_VALUES) AS NewData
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
           'DimPromotions', CONVERT(nvarchar(100), Id), OldData, NewData, Changes
    FROM @Changed;

    UPDATE p
        SET p.UpdateDate = GETDATE()
    FROM dbo.DimPromotions p
    INNER JOIN @Changed c ON c.Id = p.IdPromotion;
END;
GO
