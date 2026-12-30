CREATE TABLE [dbo].[DimWarehouses] (
    [IdWarehouse]        SMALLINT      IDENTITY (0, 1) NOT NULL,
    [WarehouseCode]      VARCHAR (10)  NOT NULL,
    [WarehouseName]      VARCHAR (100) NULL,
    [WarehouseNameShort] VARCHAR (100) NULL,
    [Active]             CHAR (1)      NULL,
    [IsMain]             CHAR (1)      NULL,
    [CreateDate]         DATETIME      NULL,
    [UpdateDate]         DATETIME      NULL
);
GO

CREATE UNIQUE NONCLUSTERED INDEX [PK_DimWarehouses_WarehouseCode]
    ON [dbo].[DimWarehouses]([WarehouseCode] ASC);
GO

ALTER TABLE [dbo].[DimWarehouses]
    ADD CONSTRAINT [DF_DimWarehouses_CreateDate] DEFAULT (getdate()) FOR [CreateDate];
GO

ALTER TABLE [dbo].[DimWarehouses]
    ADD CONSTRAINT [PK_DimWarehouses] PRIMARY KEY CLUSTERED ([IdWarehouse] ASC);
GO

ALTER TABLE [dbo].[DimWarehouses]
    ADD CONSTRAINT [CK_DimWarehouses_Active] CHECK ([Active] IS NOT NULL AND ([Active]='I' OR [Active]='A'));
GO

ALTER TABLE [dbo].[DimWarehouses]
    ADD CONSTRAINT [CK_DimWarehouses_IsMain] CHECK ([IsMain] IS NOT NULL AND ([IsMain]='N' OR [IsMain]='Y'));
GO

CREATE TRIGGER [dbo].[trg_DimWarehouses_log]
ON [dbo].[DimWarehouses]
AFTER UPDATE
AS
BEGIN
    SET NOCOUNT ON;

    -- Guarda el antes y el despues de las filas que realmente cambiaron. CreateDate y UpdateDate
    -- son fechas de Goal y no cuentan como cambio: si solo cambian ellas, no se registra nada.
    INSERT INTO dbo.DimXProcessLOG (RunId, TableName, RecordId, OldData, NewData, Changes)
    SELECT CONVERT(uniqueidentifier, SESSION_CONTEXT(N'RunId')),   -- NULL si no viene del SP
           'DimWarehouses', x.Id, x.OldData, x.NewData, c.Changes
    FROM (
        SELECT CONVERT(nvarchar(100), i.IdWarehouse) AS Id,
               (SELECT * FROM deleted  d WHERE d.IdWarehouse = i.IdWarehouse FOR JSON PATH, WITHOUT_ARRAY_WRAPPER, INCLUDE_NULL_VALUES) AS OldData,
               (SELECT * FROM inserted n WHERE n.IdWarehouse = i.IdWarehouse FOR JSON PATH, WITHOUT_ARRAY_WRAPPER, INCLUDE_NULL_VALUES) AS NewData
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
