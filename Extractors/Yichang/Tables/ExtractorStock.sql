CREATE TABLE [Yichang].[ExtractorStock] (
    [SupplierCode]          NVARCHAR (50) NOT NULL,
    [CompanyCode]           NVARCHAR (50) NULL,
    [WarehouseCode]         NVARCHAR (50) NULL,
    [WarehouseName]         NVARCHAR (50) NULL,
    [ProductCode]           NVARCHAR (50) NOT NULL,
    [Lot]                   NVARCHAR (50) NOT NULL,
    [DueDate]               NVARCHAR (50) NOT NULL,
    [UnitMinStocK]          NVARCHAR (50) NULL,
    [UnitMin]               NVARCHAR (50) NOT NULL,
    [UnitMaxStock]          NVARCHAR (50) NULL,
    [UnitMax]               NVARCHAR (50) COLLATE SQL_Latin1_General_CP850_CI_AS NULL,
    [ValuedStock]           NVARCHAR (50) NULL,
    [ProcessDate]           NVARCHAR (50) NULL,
    [IncomeConsumptionUnit] NVARCHAR (50) NOT NULL,
    [IncomeValues]          NVARCHAR (50) NULL,
    [SalesConsumptionUnit]  NVARCHAR (50) NOT NULL,
    [SalesValues]           NVARCHAR (50) NULL,
    [OtherConsumptionUnit]  NVARCHAR (50) NOT NULL,
    [OtherValues]           NVARCHAR (50) NULL,
    [Period]                NVARCHAR (50) NULL,
    [Ref1]                  VARCHAR (1)   NOT NULL,
    [Ref2]                  VARCHAR (1)   NOT NULL,
    [Ref3]                  VARCHAR (1)   NOT NULL,
    [Ref4]                  VARCHAR (1)   NOT NULL,
    [Ref5]                  VARCHAR (1)   NOT NULL,
    [Ref6]                  VARCHAR (1)   NOT NULL,
    [Ref7]                  VARCHAR (1)   NOT NULL,
    [Ref8]                  VARCHAR (1)   NOT NULL,
    [Ref9]                  VARCHAR (1)   NOT NULL,
    [Ref10]                 VARCHAR (1)   NOT NULL
);


GO

