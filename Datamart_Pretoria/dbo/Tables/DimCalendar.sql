CREATE TABLE [dbo].[DimCalendar] (
    [IdCalendar] INT  IDENTITY (1, 1) NOT NULL,
    [Date]       DATE NOT NULL,
    [FlHoliday]  INT  NOT NULL
);
GO

ALTER TABLE [dbo].[DimCalendar]
    ADD CONSTRAINT [PK_DimCalendar] PRIMARY KEY CLUSTERED ([IdCalendar] ASC);
GO

