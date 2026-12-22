CREATE TABLE [Zur].[ExtractorCustomers] (
    [SupplierCode]      VARCHAR (5)   NOT NULL,
    [CompanyCode]       VARCHAR (20)  NULL,
    [CustomerCodeX]     VARCHAR (20)  NOT NULL,
    [CustomerName]      VARCHAR (120) NULL,
    [IDTypeCode]        VARCHAR (5)   NULL,
    [IDNumber]          VARCHAR (50)  NULL,
    [AddressName]       VARCHAR (200) NULL,
    [Market]            VARCHAR (2)   NOT NULL,
    [Module]            VARCHAR (2)   NOT NULL,
    [SellerChannelName] VARCHAR (50)  NULL,
    [BusinessTypeName]  VARCHAR (50)  COLLATE SQL_Latin1_General_CP850_CI_AS NOT NULL,
    [BussinessSubType]  VARCHAR (2)   NOT NULL,
    [UbigeoCode]        CHAR (6)      NOT NULL,
    [DistrictName]      VARCHAR (100) NOT NULL,
    [Status]            VARCHAR (1)   NOT NULL,
    [X]                 INT           NOT NULL,
    [Y]                 INT           NOT NULL,
    [ParentCustomer]    VARCHAR (2)   NOT NULL,
    [DateIncome]        DATE          NULL,
    [DateUpdate]        DATE          NULL,
    [DateProcess]       VARCHAR (30)  NULL,
    [Ref1]              VARCHAR (1)   NOT NULL,
    [Ref2]              VARCHAR (1)   NOT NULL,
    [Ref3]              VARCHAR (1)   NOT NULL,
    [Ref4]              VARCHAR (1)   NOT NULL,
    [Ref5]              VARCHAR (1)   NOT NULL,
    [Ref6]              VARCHAR (1)   NOT NULL,
    [Ref7]              VARCHAR (1)   NOT NULL,
    [Ref8]              VARCHAR (1)   NOT NULL,
    [Ref9]              VARCHAR (1)   NOT NULL,
    [Ref10]             VARCHAR (1)   NOT NULL
);


GO

