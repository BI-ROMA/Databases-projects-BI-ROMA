CREATE TABLE [dbo].[DimVisitDay] (
    [IdVisitDay]        SMALLINT      IDENTITY (0, 1) NOT NULL,
    [VisitDayCode]      VARCHAR (20)  NULL,
    [VisitDayName]      VARCHAR (100) NULL,
    [VisitDayFrequency] SMALLINT      NULL,
    [IsActive]          CHAR (1)      NULL,
    [CreateDate]        DATETIME      NULL,
    [UpdateDate]        DATETIME      NULL
);
GO

ALTER TABLE [dbo].[DimVisitDay]
    ADD CONSTRAINT [DF_DimVisitDay_CreateDate] DEFAULT (getdate()) FOR [CreateDate];
GO

ALTER TABLE [dbo].[DimVisitDay]
    ADD CONSTRAINT [DF_DimVisitDay_IsActive] DEFAULT ('I') FOR [IsActive];
GO

ALTER TABLE [dbo].[DimVisitDay]
    ADD CONSTRAINT [PK_DimVisitDay] PRIMARY KEY CLUSTERED ([IdVisitDay] ASC);
GO
