CREATE TABLE [dbo].[DimOptions] (
    [IdOption] SMALLINT NOT NULL,
    [IsOption] CHAR (2) NULL
);
GO

CREATE UNIQUE NONCLUSTERED INDEX [PK_DimOptions_IsOption]
    ON [dbo].[DimOptions]([IsOption] ASC);
GO

ALTER TABLE [dbo].[DimOptions]
    ADD CONSTRAINT [PK_DimOptions] PRIMARY KEY CLUSTERED ([IdOption] ASC);
GO

