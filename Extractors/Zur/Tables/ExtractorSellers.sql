CREATE TABLE [Zur].[ExtractorSellers] (
    [SupplierCode]   VARCHAR (5)   NOT NULL,
    [CompanyCode]    VARCHAR (20)  NULL,
    [SellerCode]     SMALLINT      NOT NULL,
    [SellerName]     VARCHAR (120) NULL,
    [DocumentType]   VARCHAR (3)   NOT NULL,
    [IDNumber]       VARCHAR (50)  NULL,
    [ChannelName]    VARCHAR (50)  NULL,
    [DateIncome]     DATE          NOT NULL,
    [DateUpdate]     DATE          NOT NULL,
    [DateProcess]    VARCHAR (30)  NULL,
    [Exclusive]      INT           NOT NULL,
    [SupervisorCode] CHAR (4)      NULL,
    [SupervisorName] VARCHAR (100) NULL,
    [Ref1]           VARCHAR (1)   NOT NULL,
    [Ref2]           VARCHAR (1)   NOT NULL,
    [Ref3]           VARCHAR (1)   NOT NULL,
    [Ref4]           VARCHAR (1)   NOT NULL,
    [Ref5]           VARCHAR (1)   NOT NULL,
    [Ref6]           VARCHAR (1)   NOT NULL,
    [Ref7]           VARCHAR (1)   NOT NULL,
    [Ref8]           VARCHAR (1)   NOT NULL,
    [Ref9]           VARCHAR (1)   NOT NULL,
    [Ref10]          VARCHAR (1)   NOT NULL
);


GO

