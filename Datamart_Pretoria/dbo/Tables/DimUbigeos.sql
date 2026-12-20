CREATE TABLE [dbo].[DimUbigeos] (
    [IdUbigeo]        SMALLINT      IDENTITY (0, 1) NOT NULL,
    [UbigeoCode]      CHAR (6)      NOT NULL,
    [UbigeoName]      VARCHAR (250) NOT NULL,
    [DepartamentCode] CHAR (2)      NOT NULL,
    [DepartamentName] VARCHAR (100) NOT NULL,
    [ProvinceCode]    CHAR (2)      NOT NULL,
    [ProvinceName]    VARCHAR (100) NOT NULL,
    [DistrictCode]    CHAR (2)      NOT NULL,
    [DistrictName]    VARCHAR (100) NOT NULL,
    [CreateDate]      DATETIME      NULL,
    [UpdateDate]      DATETIME      NULL,
    [IsActive]        CHAR (1)      NULL
);
GO

CREATE UNIQUE NONCLUSTERED INDEX [PK_DimUbigeos_UbigeoCode]
    ON [dbo].[DimUbigeos]([UbigeoCode] ASC);
GO

ALTER TABLE [dbo].[DimUbigeos]
    ADD CONSTRAINT [DF_DimUbigeos_CreateDate] DEFAULT (getdate()) FOR [CreateDate];
GO

ALTER TABLE [dbo].[DimUbigeos]
    ADD CONSTRAINT [DF_DimUbigeos_IsActive] DEFAULT ('I') FOR [IsActive];
GO

ALTER TABLE [dbo].[DimUbigeos]
    ADD CONSTRAINT [PK_DimUbigeos] PRIMARY KEY CLUSTERED ([IdUbigeo] ASC);
GO
