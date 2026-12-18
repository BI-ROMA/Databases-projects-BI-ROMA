CREATE TABLE [dbo].[DimOptions] (
    [IdOption] SMALLINT NOT NULL,
    [IsOption] CHAR (2) NULL
);
GO

ALTER TABLE [dbo].[DimOptions]
    ADD CONSTRAINT [PK_DimOptions] PRIMARY KEY CLUSTERED ([IdOption] ASC);
GO

