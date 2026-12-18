CREATE TABLE [dbo].[DimVisitDay] (
    [IdVisitDay]        SMALLINT     IDENTITY (1, 1) NOT NULL,
    [VisitDayCode]      VARCHAR (10) NULL,
    [VisitDayName]      VARCHAR (50) NULL,
    [VisitDayFrequency] SMALLINT     NULL,
    [VisitDayCodeX]     VARCHAR (50) NULL
);
GO

ALTER TABLE [dbo].[DimVisitDay]
    ADD CONSTRAINT [PK_DimVisitDay] PRIMARY KEY CLUSTERED ([IdVisitDay] ASC);
GO

