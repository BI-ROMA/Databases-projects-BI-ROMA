CREATE TABLE [Yichang].[ExtractorCustomers] (
    [SupplierCode]      NVARCHAR (50)  NOT NULL,
    [CompanyCode]       NVARCHAR (50)  NULL,
    [CustomerCodeX]     NVARCHAR (50)  NOT NULL,
    [CustomerName]      NVARCHAR (300) NULL,
    [DocumentType]      NVARCHAR (50)  NULL,
    [DocumentNumber]    NVARCHAR (50)  NULL,
    [CustomerAddress]   NVARCHAR (300) NULL,
    [Market]            NVARCHAR (50)  NOT NULL,
    [Module]            NVARCHAR (50)  NOT NULL,
    [SellerChannelName] NVARCHAR (50)  NULL,
    [BusinessTypeName]  NVARCHAR (50)  COLLATE SQL_Latin1_General_CP850_CI_AS NULL,
    [BussinessSubType]  NVARCHAR (50)  NOT NULL,
    [UbigeoCode]        NVARCHAR (50)  NULL,
    [Distrit]           NVARCHAR (50)  NULL,
    [Status]            NVARCHAR (50)  NOT NULL,
    [X]                 NVARCHAR (50)  NOT NULL,
    [Y]                 NVARCHAR (50)  NOT NULL,
    [ParentCustomer]    NVARCHAR (50)  NOT NULL,
    [DateIncome]        NVARCHAR (50)  NULL,
    [DateUpdate]        NVARCHAR (50)  NULL,
    [DateProcess]       NVARCHAR (50)  NULL,
    [Ref1]              VARCHAR (1)    NOT NULL,
    [Ref2]              VARCHAR (1)    NOT NULL,
    [Ref3]              VARCHAR (1)    NOT NULL,
    [Ref4]              VARCHAR (1)    NOT NULL,
    [Ref5]              VARCHAR (1)    NOT NULL,
    [Ref6]              VARCHAR (1)    NOT NULL,
    [Ref7]              VARCHAR (1)    NOT NULL,
    [Ref8]              VARCHAR (1)    NOT NULL,
    [Ref9]              VARCHAR (1)    NOT NULL,
    [Ref10]             VARCHAR (1)    NOT NULL,
    [rn]                NCHAR (10)     NULL
);


GO

