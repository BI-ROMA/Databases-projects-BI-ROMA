CREATE TABLE [dbo].[DimDocuments] (
    [IdDocument]     INT          IDENTITY (0, 1) NOT NULL,
    [DocumentCode]   VARCHAR (30) NOT NULL,
    [DocumentType]   CHAR (2)     NULL,
    [Series]         VARCHAR (10) NULL,
    [Number]         VARCHAR (20) NULL,
    [DocumentDate]   DATE         NULL,
    [DocumentStatus] VARCHAR (20) NULL,
    [IdOrder]        INT          NOT NULL,
    [IsActive]       CHAR (1)     NULL,
    [CreateDate]     DATETIME     NULL,
    [UpdateDate]     DATETIME     NULL
);
GO

CREATE UNIQUE NONCLUSTERED INDEX [PK_DimDocuments_DocumentCode]
    ON [dbo].[DimDocuments]([DocumentCode] ASC);
GO

ALTER TABLE [dbo].[DimDocuments]
    ADD CONSTRAINT [FK_DimDocuments_DimOrders] FOREIGN KEY ([IdOrder]) REFERENCES [dbo].[DimOrders] ([IdOrder]);
GO

ALTER TABLE [dbo].[DimDocuments]
    ADD CONSTRAINT [DF_DimDocuments_IdOrder] DEFAULT ((0)) FOR [IdOrder];
GO

ALTER TABLE [dbo].[DimDocuments]
    ADD CONSTRAINT [DF_DimDocuments_CreateDate] DEFAULT (getdate()) FOR [CreateDate];
GO

ALTER TABLE [dbo].[DimDocuments]
    ADD CONSTRAINT [PK_DimDocuments] PRIMARY KEY CLUSTERED ([IdDocument] ASC);
GO
