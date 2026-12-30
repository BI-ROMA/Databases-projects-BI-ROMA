CREATE TABLE [dbo].[DimDates] (
    [DateKey]            INT          NOT NULL,
    [Date]               DATE         NOT NULL,
    [Year]               SMALLINT     NOT NULL,
    [Month]              SMALLINT     NOT NULL,
    [Day]                SMALLINT     NOT NULL,
    [MonthKey]           CHAR (6)     NULL,
    [MonthName]          VARCHAR (20) NULL,
    [MonthYearAbrv]      VARCHAR (20) NULL,
    [DayWeekNumber]      NCHAR (10)   NULL,
    [DayName]            VARCHAR (20) NULL,
    [DayNameAbrv]        VARCHAR (20) NULL,
    [DayNameNumAbrv]     VARCHAR (20) NULL,
    [DateNameNumFull]    VARCHAR (20) NULL,
    [WeekKey]            INT          NULL,
    [WeekNameNumFull]    VARCHAR (20) NULL,
    [WeekDay]            VARCHAR (50) NULL,
    [QuarterKey]         INT          NULL,
    [QuarterNameAbrv]    VARCHAR (20) NULL,
    [QuarterNameNumFull] VARCHAR (20) NULL,
    [FortNightKey]       INT          NULL,
    [FortNightName]      VARCHAR (20) NULL,
    [WorkingDayKey]      INT          NULL,
    [WorkingDayNum]      SMALLINT     NULL,
    [NoWorkingDayNum]    SMALLINT     NULL,
    [DaysLeftToEnd]      SMALLINT     NULL,
    [Holiday]            BIT          NULL
);
GO

CREATE UNIQUE NONCLUSTERED INDEX [PK_DimDates_Date]
    ON [dbo].[DimDates]([Date] ASC);
GO

ALTER TABLE [dbo].[DimDates]
    ADD CONSTRAINT [PK_DimDates] PRIMARY KEY CLUSTERED ([DateKey] ASC);
GO

