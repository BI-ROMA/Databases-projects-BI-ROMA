CREATE TABLE [dw].[REPORTE_DIGITACION] (
    [OrderCode]       INT             NOT NULL,
    [OrderDetail]     INT             NULL,
    [DateKey]         CHAR (8)        COLLATE SQL_Latin1_General_CP850_CI_AS NULL,
    [RegisterDate]    DATETIME        NOT NULL,
    [Hour]            INT             NULL,
    [Minute]          INT             NULL,
    [CustomerCode]    VARCHAR (10)    COLLATE SQL_Latin1_General_CP850_CI_AS NULL,
    [AddressCode]     VARCHAR (3)     COLLATE SQL_Latin1_General_CP850_CI_AS NULL,
    [SupplierCode]    NVARCHAR (15)   COLLATE SQL_Latin1_General_CP850_CI_AS NULL,
    [CategoryCode]    NVARCHAR (15)   COLLATE SQL_Latin1_General_CP850_CI_AS NULL,
    [ProductCode]     NVARCHAR (20)   COLLATE SQL_Latin1_General_CP850_CI_AS NULL,
    [PortfolioCode]   VARCHAR (10)    COLLATE SQL_Latin1_General_CP850_CI_AS NULL,
    [TeamCode]        VARCHAR (10)    COLLATE SQL_Latin1_General_CP850_CI_AS NULL,
    [TerritoryCode]   VARCHAR (10)    COLLATE SQL_Latin1_General_CP850_CI_AS NULL,
    [ChannelCode]     VARCHAR (5)     COLLATE SQL_Latin1_General_CP850_CI_AS NULL,
    [SellerCode]      VARCHAR (10)    COLLATE SQL_Latin1_General_CP850_CI_AS NULL,
    [SupervisorCode]  VARCHAR (10)    COLLATE SQL_Latin1_General_CP850_CI_AS NULL,
    [ManagerCode]     VARCHAR (10)    COLLATE SQL_Latin1_General_CP850_CI_AS NULL,
    [LineNumber]      INT             NULL,
    [TotalUnits]      NUMERIC (31, 6) NULL,
    [PackagePrice]    NUMERIC (10, 2) NULL,
    [PackageQuantity] INT             NULL,
    [UnitPrice]       NUMERIC (10, 2) NULL,
    [UnitQuantity]    INT             NULL,
    [TotalWithIGV]    NUMERIC (14, 4) NULL,
    [UME]             NUMERIC (14, 4) NULL,
    [Weight]          NUMERIC (14, 4) NULL,
    [OrderTypeCode]   VARCHAR (20)    COLLATE SQL_Latin1_General_CP850_CI_AS NOT NULL,
    [MigrationStatus] CHAR (1)        COLLATE SQL_Latin1_General_CP850_CI_AS NULL,
    [OrderSource]     VARCHAR (50)    NULL,
    [discount]        DECIMAL (18, 6) NULL,
    [origdiscount]    DECIMAL (18, 6) NULL,
    [value]           DECIMAL (18, 6) NULL
);


GO

