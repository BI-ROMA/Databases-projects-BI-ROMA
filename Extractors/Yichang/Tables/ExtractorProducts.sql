CREATE TABLE [Yichang].[ExtractorProducts] (
    [SupplierCode] NVARCHAR (50)  NOT NULL,
    [CompanyCode]  NVARCHAR (50)  NULL,
    [ProductCode]  NVARCHAR (50)  NOT NULL,
    [ProductName]  NVARCHAR (250) NULL,
    [EAN]          NVARCHAR (50)  NOT NULL,
    [DUN]          NVARCHAR (50)  NOT NULL,
    [BoxFactor]    NVARCHAR (50)  NULL,
    [Weight]       NVARCHAR (50)  NULL,
    [FlagBonus]    NVARCHAR (50)  NOT NULL,
    [Tax]          NVARCHAR (50)  NOT NULL,
    [BuyPrice]     NVARCHAR (50)  NOT NULL,
    [SalePrice]    NVARCHAR (50)  NOT NULL,
    [AveragePrice] NVARCHAR (50)  NOT NULL,
    [ProcessDate]  NVARCHAR (50)  NULL,
    [Ref1]         VARCHAR (1)    NOT NULL,
    [Ref2]         VARCHAR (1)    NOT NULL,
    [Ref3]         VARCHAR (1)    NOT NULL,
    [Ref4]         VARCHAR (1)    NOT NULL,
    [Ref5]         VARCHAR (1)    NOT NULL,
    [Ref6]         VARCHAR (1)    NOT NULL,
    [Ref7]         VARCHAR (1)    NOT NULL,
    [Ref8]         VARCHAR (1)    NOT NULL,
    [Ref9]         VARCHAR (1)    NOT NULL,
    [Ref10]        VARCHAR (1)    NOT NULL
);


GO

