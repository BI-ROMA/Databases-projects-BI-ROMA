CREATE TABLE [dbo].[DimCalendar] (
    [IdCalendar]        INT  IDENTITY (1, 1) NOT NULL,
    [Date]              DATE NOT NULL,
    [FlHolidayChiclayo] INT  NOT NULL,
    [FlHolidayJaen]     INT  NOT NULL,
    [FlHolidayPiura]    INT  NOT NULL
);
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
