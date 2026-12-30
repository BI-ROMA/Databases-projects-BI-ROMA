CREATE TABLE [dbo].[DimCustomers] (
    [IdCustomer]     INT           IDENTITY (0, 1) NOT NULL,
    [CustomerCode]   VARCHAR (15)  NOT NULL,
    [CustomerName]   VARCHAR (150) NULL,
    [CustomerCodeX]  VARCHAR (30)  NOT NULL,
    [CustomerType]   VARCHAR (50)  NULL,
    [IdBusinessType] SMALLINT      NOT NULL,
    [AddressCode]    VARCHAR (10)  NOT NULL,
    [AddressName]    VARCHAR (200) NULL,
    [IdIDType]       SMALLINT      NOT NULL,
    [IDNumber]       VARCHAR (50)  NULL,
    [Latitude]       FLOAT (53)    NULL,
    [Longitude]      FLOAT (53)    NULL,
    [IdUbigeo]       SMALLINT      NOT NULL,
    [Phone]          VARCHAR (50)  NULL,
    [Email]          VARCHAR (150) NULL,
    [IsActive]       CHAR (1)      NULL,
    [CreateDate]     DATETIME      NULL,
    [UpdateDate]     DATETIME      NULL
);
GO

CREATE UNIQUE NONCLUSTERED INDEX [PK_DimCustomers_CustomerCodeX]
    ON [dbo].[DimCustomers]([CustomerCodeX] ASC);
GO

CREATE NONCLUSTERED INDEX [IX_DimCustomers_CustomerCode]
    ON [dbo].[DimCustomers]([CustomerCode] ASC);
GO

ALTER TABLE [dbo].[DimCustomers]
    ADD CONSTRAINT [FK_DimCustomers_DimBusinessType] FOREIGN KEY ([IdBusinessType]) REFERENCES [dbo].[DimBusinessType] ([IdBusinessType]);
GO

ALTER TABLE [dbo].[DimCustomers]
    ADD CONSTRAINT [FK_DimCustomers_DimIDTypes] FOREIGN KEY ([IdIDType]) REFERENCES [dbo].[DimIDTypes] ([IdIDType]);
GO

ALTER TABLE [dbo].[DimCustomers]
    ADD CONSTRAINT [FK_DimCustomers_DimUbigeos] FOREIGN KEY ([IdUbigeo]) REFERENCES [dbo].[DimUbigeos] ([IdUbigeo]);
GO

ALTER TABLE [dbo].[DimCustomers]
    ADD CONSTRAINT [DF_DimCustomers_IdBusinessType] DEFAULT ((0)) FOR [IdBusinessType];
GO

ALTER TABLE [dbo].[DimCustomers]
    ADD CONSTRAINT [DF_DimCustomers_IdIDType] DEFAULT ((0)) FOR [IdIDType];
GO

ALTER TABLE [dbo].[DimCustomers]
    ADD CONSTRAINT [DF_DimCustomers_IdUbigeo] DEFAULT ((0)) FOR [IdUbigeo];
GO

ALTER TABLE [dbo].[DimCustomers]
    ADD CONSTRAINT [DF_DimCustomers_CreateDate] DEFAULT (getdate()) FOR [CreateDate];
GO

ALTER TABLE [dbo].[DimCustomers]
    ADD CONSTRAINT [DF_DimCustomers_IsActive] DEFAULT ('I') FOR [IsActive];
GO

ALTER TABLE [dbo].[DimCustomers]
    ADD CONSTRAINT [PK_DimCustomers] PRIMARY KEY CLUSTERED ([IdCustomer] ASC);
GO

ALTER TABLE [dbo].[DimCustomers]
    ADD CONSTRAINT [CK_DimCustomers_IsActive] CHECK ([IsActive] IS NOT NULL AND ([IsActive]='I' OR [IsActive]='A'));
GO

CREATE TRIGGER [dbo].[trg_DimCustomers_log]
ON [dbo].[DimCustomers]
AFTER UPDATE
AS
BEGIN
    SET NOCOUNT ON;

    -- Guarda el antes y el despues de las filas que realmente cambiaron. CreateDate y UpdateDate
    -- son fechas de Goal y no cuentan como cambio: si solo cambian ellas, no se registra nada.
    INSERT INTO dbo.DimXProcessLOG (RunId, TableName, RecordId, OldData, NewData, Changes)
    SELECT CONVERT(uniqueidentifier, SESSION_CONTEXT(N'RunId')),   -- NULL si no viene del SP
           'DimCustomers', x.Id, x.OldData, x.NewData, c.Changes
    FROM (
        -- inserted y deleted se unen una sola vez: con miles de clientes, buscar fila por fila es muy lento
        SELECT CONVERT(nvarchar(100), i.IdCustomer) AS Id,
               (SELECT d.* FOR JSON PATH, WITHOUT_ARRAY_WRAPPER, INCLUDE_NULL_VALUES) AS OldData,
               (SELECT i.* FOR JSON PATH, WITHOUT_ARRAY_WRAPPER, INCLUDE_NULL_VALUES) AS NewData
        FROM inserted i
        INNER JOIN deleted d ON d.IdCustomer = i.IdCustomer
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
