CREATE TABLE [dbo].[DimBusinessType] (
    [IdBusinessType]       SMALLINT      IDENTITY (0, 1) NOT NULL,
    [BusinessTypeCode]     VARCHAR (20)  NOT NULL,
    [BusinessTypeName]     VARCHAR (100) NULL,
    [SubBusinessTypeCode]  VARCHAR (20)  NOT NULL,
    [SubBusinessTypeName]  VARCHAR (100) NULL,
    [SubBusinessTypeName2] VARCHAR (50)  NULL,
    [IsActive]             CHAR (1)      NULL,
    [CreateDate]           DATETIME      NULL,
    [UpdateDate]           DATETIME      NULL
);
GO

CREATE UNIQUE NONCLUSTERED INDEX [PK_DimBusinessType_BusinessTypeCode]
    ON [dbo].[DimBusinessType]([BusinessTypeCode] ASC, [SubBusinessTypeCode] ASC);
GO

ALTER TABLE [dbo].[DimBusinessType]
    ADD CONSTRAINT [DF_DimBusinessType_CreateDate] DEFAULT (getdate()) FOR [CreateDate];
GO

ALTER TABLE [dbo].[DimBusinessType]
    ADD CONSTRAINT [DF_DimBusinessType_IsActive] DEFAULT ('I') FOR [IsActive];
GO

ALTER TABLE [dbo].[DimBusinessType]
    ADD CONSTRAINT [PK_DimBusinessType] PRIMARY KEY CLUSTERED ([IdBusinessType] ASC);
GO
