CREATE TABLE [dbo].[DimSupervisors] (
    [IdSupervisor]        SMALLINT      IDENTITY (0, 1) NOT NULL,
    [SupervisorCode]      VARCHAR (20)  NOT NULL,
    [SupervisorName]      VARCHAR (120) NULL,
    [SupervisorNameShort] VARCHAR (50)  NULL,
    [SupervisorLogin]     VARCHAR (100) NULL,
    [IdIDType]            SMALLINT      NOT NULL,
    [IDNumber]            VARCHAR (50)  NULL,
    [Phone]               VARCHAR (50)  NULL,
    [Email]               VARCHAR (150) NULL,
    [IdSalesHead]         SMALLINT      NOT NULL,
    [CreateDate]          DATETIME      NULL,
    [IsActive]            CHAR (1)      NULL,
    [UpdateDate]          DATETIME      NULL
);
GO

CREATE UNIQUE NONCLUSTERED INDEX [PK_DimSupervisors_SupervisorCode]
    ON [dbo].[DimSupervisors]([SupervisorCode] ASC);
GO

ALTER TABLE [dbo].[DimSupervisors]
    ADD CONSTRAINT [FK_DimSupervisors_DimIDTypes] FOREIGN KEY ([IdIDType]) REFERENCES [dbo].[DimIDTypes] ([IdIDType]);
GO

ALTER TABLE [dbo].[DimSupervisors]
    ADD CONSTRAINT [FK_DimSupervisors_DimSalesHeads] FOREIGN KEY ([IdSalesHead]) REFERENCES [dbo].[DimSalesHeads] ([IdSalesHead]);
GO

ALTER TABLE [dbo].[DimSupervisors]
    ADD CONSTRAINT [DF_DimSupervisors_IdIDType] DEFAULT ((0)) FOR [IdIDType];
GO

ALTER TABLE [dbo].[DimSupervisors]
    ADD CONSTRAINT [DF_DimSupervisors_IdSalesHead] DEFAULT ((0)) FOR [IdSalesHead];
GO

ALTER TABLE [dbo].[DimSupervisors]
    ADD CONSTRAINT [DF_DimSupervisors_CreateDate] DEFAULT (getdate()) FOR [CreateDate];
GO

ALTER TABLE [dbo].[DimSupervisors]
    ADD CONSTRAINT [DF_DimSupervisors_IsActive] DEFAULT ('A') FOR [IsActive];
GO

ALTER TABLE [dbo].[DimSupervisors]
    ADD CONSTRAINT [PK_DimSupervisors] PRIMARY KEY CLUSTERED ([IdSupervisor] ASC);
GO

CREATE TRIGGER [dbo].[trg_DimSupervisors_log]
ON [dbo].[DimSupervisors]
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
        SELECT i.IdSupervisor AS Id,
               (SELECT * FROM deleted  d WHERE d.IdSupervisor = i.IdSupervisor FOR JSON PATH, WITHOUT_ARRAY_WRAPPER, INCLUDE_NULL_VALUES) AS OldData,
               (SELECT * FROM inserted n WHERE n.IdSupervisor = i.IdSupervisor FOR JSON PATH, WITHOUT_ARRAY_WRAPPER, INCLUDE_NULL_VALUES) AS NewData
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
           'DimSupervisors', CONVERT(nvarchar(100), Id), OldData, NewData, Changes
    FROM @Changed;

    UPDATE t
        SET t.UpdateDate = GETDATE()
    FROM dbo.DimSupervisors t
    INNER JOIN @Changed c ON c.Id = t.IdSupervisor;
END;
GO
