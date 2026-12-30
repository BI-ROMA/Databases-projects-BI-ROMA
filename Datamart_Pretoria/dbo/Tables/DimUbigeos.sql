CREATE TABLE [dbo].[DimUbigeos] (
    [IdUbigeo]        SMALLINT      IDENTITY (0, 1) NOT NULL,
    [UbigeoCode]      CHAR (6)      NOT NULL,
    [UbigeoName]      VARCHAR (250) NOT NULL,
    [DepartamentCode] CHAR (2)      NOT NULL,
    [DepartamentName] VARCHAR (100) NOT NULL,
    [ProvinceCode]    CHAR (2)      NOT NULL,
    [ProvinceName]    VARCHAR (100) NOT NULL,
    [DistrictCode]    CHAR (2)      NOT NULL,
    [DistrictName]    VARCHAR (100) NOT NULL,
    [IsActive]        CHAR (1)      NULL,
    [CreateDate]      DATETIME      NULL,
    [UpdateDate]      DATETIME      NULL
);
GO

CREATE UNIQUE NONCLUSTERED INDEX [PK_DimUbigeos_UbigeoCode]
    ON [dbo].[DimUbigeos]([UbigeoCode] ASC);
GO

ALTER TABLE [dbo].[DimUbigeos]
    ADD CONSTRAINT [DF_DimUbigeos_CreateDate] DEFAULT (getdate()) FOR [CreateDate];
GO

ALTER TABLE [dbo].[DimUbigeos]
    ADD CONSTRAINT [DF_DimUbigeos_IsActive] DEFAULT ('I') FOR [IsActive];
GO

ALTER TABLE [dbo].[DimUbigeos]
    ADD CONSTRAINT [PK_DimUbigeos] PRIMARY KEY CLUSTERED ([IdUbigeo] ASC);
GO

ALTER TABLE [dbo].[DimUbigeos]
    ADD CONSTRAINT [CK_DimUbigeos_IsActive] CHECK ([IsActive] IS NOT NULL AND ([IsActive]='I' OR [IsActive]='A'));
GO

CREATE TRIGGER [dbo].[trg_DimUbigeos_log]
ON [dbo].[DimUbigeos]
AFTER UPDATE
AS
BEGIN
    SET NOCOUNT ON;

    -- Guarda el antes y el despues de las filas que realmente cambiaron. CreateDate y UpdateDate
    -- son fechas de Goal y no cuentan como cambio: si solo cambian ellas, no se registra nada.
    INSERT INTO dbo.DimXProcessLOG (RunId, TableName, RecordId, OldData, NewData, Changes)
    SELECT CONVERT(uniqueidentifier, SESSION_CONTEXT(N'RunId')),   -- NULL si no viene del SP
           'DimUbigeos', x.Id, x.OldData, x.NewData, c.Changes
    FROM (
        SELECT CONVERT(nvarchar(100), i.IdUbigeo) AS Id,
               (SELECT * FROM deleted  d WHERE d.IdUbigeo = i.IdUbigeo FOR JSON PATH, WITHOUT_ARRAY_WRAPPER, INCLUDE_NULL_VALUES) AS OldData,
               (SELECT * FROM inserted n WHERE n.IdUbigeo = i.IdUbigeo FOR JSON PATH, WITHOUT_ARRAY_WRAPPER, INCLUDE_NULL_VALUES) AS NewData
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
