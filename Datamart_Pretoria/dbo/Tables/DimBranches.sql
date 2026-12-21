CREATE TABLE [dbo].[DimBranches] (
    [IdBranch]   SMALLINT      IDENTITY (0, 1) NOT NULL,
    [BranchCode] VARCHAR (20)  NOT NULL,
    [BranchName] VARCHAR (100) NULL,
    [IdUbigeo]   SMALLINT      NOT NULL,
    [CreateDate] DATETIME      NULL,
    [UpdateDate] DATETIME      NULL,
    [IsActive]   CHAR (1)      NULL,
    [IdWarehouse] SMALLINT     NULL
);
GO

ALTER TABLE [dbo].[DimBranches]
    ADD CONSTRAINT [FK_DimBranches_DimUbigeos] FOREIGN KEY ([IdUbigeo]) REFERENCES [dbo].[DimUbigeos] ([IdUbigeo]);
GO

ALTER TABLE [dbo].[DimBranches]
    ADD CONSTRAINT [FK_DimBranches_DimWarehouses] FOREIGN KEY ([IdWarehouse]) REFERENCES [dbo].[DimWarehouses] ([IdWarehouse]);
GO

ALTER TABLE [dbo].[DimBranches]
    ADD CONSTRAINT [DF_DimBranches_IdUbigeo] DEFAULT ((0)) FOR [IdUbigeo];
GO

ALTER TABLE [dbo].[DimBranches]
    ADD CONSTRAINT [DF_DimBranches_CreateDate] DEFAULT (getdate()) FOR [CreateDate];
GO

ALTER TABLE [dbo].[DimBranches]
    ADD CONSTRAINT [DF_DimBranches_IsActive] DEFAULT ('I') FOR [IsActive];
GO

ALTER TABLE [dbo].[DimBranches]
    ADD CONSTRAINT [PK_DimBranches] PRIMARY KEY CLUSTERED ([IdBranch] ASC);
GO
