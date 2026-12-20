CREATE TABLE [dbo].[DimTeamGroups] (
    [IdTeamGroup]   SMALLINT      IDENTITY (0, 1) NOT NULL,
    [TeamGroupCode] VARCHAR (20)  NOT NULL,
    [TeamGroupName] VARCHAR (100) NULL,
    [CreateDate]    DATETIME      NULL,
    [UpdateDate]    DATETIME      NULL,
    [IsActive]      CHAR (1)      NULL
);
GO

ALTER TABLE [dbo].[DimTeamGroups]
    ADD CONSTRAINT [DF_DimTeamGroups_CreateDate] DEFAULT (getdate()) FOR [CreateDate];
GO

ALTER TABLE [dbo].[DimTeamGroups]
    ADD CONSTRAINT [DF_DimTeamGroups_IsActive] DEFAULT ('I') FOR [IsActive];
GO

ALTER TABLE [dbo].[DimTeamGroups]
    ADD CONSTRAINT [PK_DimTeamGroups] PRIMARY KEY CLUSTERED ([IdTeamGroup] ASC);
GO
