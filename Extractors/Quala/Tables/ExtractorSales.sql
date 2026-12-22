CREATE TABLE [Quala].[ExtractorSales] (
    [NumberInvoice]       VARCHAR (30)    NOT NULL,
    [ProductCode]         VARCHAR (20)    NOT NULL,
    [ProductName]         VARCHAR (250)   NULL,
    [Unit]                VARCHAR (3)     NOT NULL,
    [TotalSaleWithoutIGV] DECIMAL (18, 2) NULL,
    [Quantity]            DECIMAL (18, 5) NOT NULL,
    [SellerCode]          SMALLINT        NOT NULL,
    [SellerName]          VARCHAR (120)   NULL,
    [SupervisorCode]      NVARCHAR (8)    NOT NULL,
    [SupervisorName]      VARCHAR (150)   NULL,
    [CustomerCode]        VARCHAR (15)    NOT NULL,
    [Date]                VARCHAR (30)    NULL,
    [CompanyCode]         VARCHAR (2)     NOT NULL,
    [Period]              CHAR (6)        NULL
);


GO

