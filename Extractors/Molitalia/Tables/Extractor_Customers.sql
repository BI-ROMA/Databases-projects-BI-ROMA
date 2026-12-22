CREATE TABLE [Molitalia].[Extractor_Customers] (
    [WarehouseCode]    NCHAR (10)      NULL,
    [CustomerCode]     VARCHAR (15)    NOT NULL,
    [BusinessTypeCode] VARCHAR (10)    NULL,
    [UbigeoCode]       CHAR (6)        NOT NULL,
    [IDNumber]         VARCHAR (50)    NULL,
    [CustomerName]     VARCHAR (120)   NULL,
    [AddressName]      VARCHAR (200)   NULL,
    [Latitude]         FLOAT (53)      NULL,
    [Longitude]        FLOAT (53)      NULL,
    [CreditLine]       NUMERIC (18, 6) NULL,
    [day]              INT             NOT NULL,
    [Frecuency]        VARCHAR (1)     NOT NULL,
    [IdIDType]         SMALLINT        NOT NULL,
    [IdChannel]        SMALLINT        NOT NULL,
    [RouteCode]        VARCHAR (20)    NULL
);


GO

