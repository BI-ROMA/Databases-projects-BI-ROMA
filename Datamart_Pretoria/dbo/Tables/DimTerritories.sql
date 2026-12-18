CREATE TABLE [dbo].[DimTerritories] (
    [IdTerritory]    SMALLINT      IDENTITY (0, 1) NOT NULL,
    [TerritoryCode]  VARCHAR (20)  NULL,
    [TerritoryName]  VARCHAR (100) NULL,
    [TerritoryNameX] VARCHAR (50)  NULL,
    [ZoneName]       VARCHAR (50)  NULL,
    [RegionName]     VARCHAR (50)  NULL,
    [Active]         CHAR (1)      NULL
);
GO

ALTER TABLE [dbo].[DimTerritories]
    ADD CONSTRAINT [PK_DimTerritories] PRIMARY KEY CLUSTERED ([IdTerritory] ASC);
GO
