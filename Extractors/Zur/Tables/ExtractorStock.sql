CREATE TABLE [Zur].[ExtractorStock] (
    [SupplierCode]          VARCHAR (5)     NOT NULL,
    [CompanyCode]           VARCHAR (20)    NULL,
    [WarehouseCode]         VARCHAR (10)    NULL,
    [WarehouseName]         VARCHAR (100)   NULL,
    [ProductCode]           VARCHAR (20)    NOT NULL,
    [Lot]                   VARCHAR (2)     NOT NULL,
    [DueDate]               VARCHAR (10)    NOT NULL,
    [UnitMinStock]          INT             NULL,
    [UnitMin]               VARCHAR (3)     NOT NULL,
    [UnitMaxStock]          DECIMAL (18, 4) NULL,
    [UnitMax]               NVARCHAR (20)   COLLATE SQL_Latin1_General_CP850_CI_AS NULL,
    [UnitMaxValuedStock]    DECIMAL (18, 4) NULL,
    [ProcessDate]           VARCHAR (30)    NULL,
    [IncomeConsumptionUnit] INT             NOT NULL,
    [IncomeValues]          DECIMAL (18, 4) NULL,
    [SalesConsumptionUnit]  INT             NOT NULL,
    [SalesValues]           DECIMAL (18, 4) NULL,
    [OtherConsuMptionUnit]  INT             NOT NULL,
    [OtherValues]           DECIMAL (18, 4) NULL,
    [Period]                VARCHAR (2)     NULL,
    [Ref1]                  VARCHAR (1)     NOT NULL,
    [Ref2]                  VARCHAR (1)     NOT NULL,
    [Ref3]                  VARCHAR (1)     NOT NULL,
    [Ref4]                  VARCHAR (1)     NOT NULL,
    [Ref5]                  VARCHAR (1)     NOT NULL,
    [Ref6]                  VARCHAR (1)     NOT NULL,
    [Ref7]                  VARCHAR (1)     NOT NULL,
    [Ref8]                  VARCHAR (1)     NOT NULL,
    [Ref9]                  VARCHAR (1)     NOT NULL,
    [Ref10]                 VARCHAR (1)     NOT NULL
);


GO

