CREATE TABLE [dbo].[DimCalendar] (
    [IdCalendar]        INT  IDENTITY (1, 1) NOT NULL,
    [Date]              DATE NOT NULL,
    [FlHolidayChiclayo] INT  NOT NULL,
    [FlHolidayJaen]     INT  NOT NULL,
    [FlHolidayPiura]    INT  NOT NULL
);
GO

CREATE UNIQUE NONCLUSTERED INDEX [PK_DimCalendar_Date]
    ON [dbo].[DimCalendar]([Date] ASC);
GO

ALTER TABLE [dbo].[DimCalendar]
    ADD CONSTRAINT [DF_DimCalendar_FlHolidayChiclayo] DEFAULT ((0)) FOR [FlHolidayChiclayo];
GO

ALTER TABLE [dbo].[DimCalendar]
    ADD CONSTRAINT [DF_DimCalendar_FlHolidayJaen] DEFAULT ((0)) FOR [FlHolidayJaen];
GO

ALTER TABLE [dbo].[DimCalendar]
    ADD CONSTRAINT [DF_DimCalendar_FlHolidayPiura] DEFAULT ((0)) FOR [FlHolidayPiura];
GO

ALTER TABLE [dbo].[DimCalendar]
    ADD CONSTRAINT [PK_DimCalendar] PRIMARY KEY CLUSTERED ([IdCalendar] ASC);
GO

ALTER TABLE [dbo].[DimCalendar]
    ADD CONSTRAINT [CK_DimCalendar_FlHoliday] CHECK (([FlHolidayChiclayo]=(1) OR [FlHolidayChiclayo]=(0)) AND ([FlHolidayJaen]=(1) OR [FlHolidayJaen]=(0)) AND ([FlHolidayPiura]=(1) OR [FlHolidayPiura]=(0)));
GO

CREATE TRIGGER [dbo].[trg_DimCalendar_log]
ON [dbo].[DimCalendar]
AFTER UPDATE
AS
BEGIN
    SET NOCOUNT ON;

    -- Guarda el antes y el despues de los dias que realmente cambiaron. Los feriados se marcan a
    -- mano (el SP solo agrega los dias nuevos), asi que aqui queda quien marco o desmarco cada dia.
    INSERT INTO dbo.DimXProcessLOG (RunId, TableName, RecordId, OldData, NewData, Changes)
    SELECT CONVERT(uniqueidentifier, SESSION_CONTEXT(N'RunId')),   -- NULL si se cambia a mano
           'DimCalendar', x.Id, x.OldData, x.NewData, c.Changes
    FROM (
        SELECT CONVERT(nvarchar(100), i.IdCalendar) AS Id,
               (SELECT * FROM deleted  d WHERE d.IdCalendar = i.IdCalendar FOR JSON PATH, WITHOUT_ARRAY_WRAPPER, INCLUDE_NULL_VALUES) AS OldData,
               (SELECT * FROM inserted n WHERE n.IdCalendar = i.IdCalendar FOR JSON PATH, WITHOUT_ARRAY_WRAPPER, INCLUDE_NULL_VALUES) AS NewData
        FROM inserted i
    ) x
    CROSS APPLY (   -- solo los campos que cambiaron: "Campo: antes -> despues | ..."
        SELECT STRING_AGG(CONCAT(a.[key], ': ', ISNULL(a.[value], 'NULL'), ' -> ', ISNULL(n.[value], 'NULL')), ' | ')
        FROM OPENJSON(x.OldData) a
        INNER JOIN OPENJSON(x.NewData) n ON n.[key] = a.[key]
        WHERE NOT EXISTS (SELECT a.[value] INTERSECT SELECT n.[value])
    ) c (Changes)
    WHERE c.Changes IS NOT NULL;
END;
GO
