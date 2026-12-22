CREATE TABLE [Mondelez].[Products_Promotion] (
    [ProductCode]  NVARCHAR (50)  COLLATE SQL_Latin1_General_CP850_CI_AS NOT NULL,
    [ProductName]  NVARCHAR (100) COLLATE SQL_Latin1_General_CP850_CI_AS NOT NULL,
    [ProductCode2] NVARCHAR (50)  COLLATE SQL_Latin1_General_CP850_CI_AS NOT NULL,
    [ProductName2] NVARCHAR (50)  COLLATE SQL_Latin1_General_CP850_CI_AS NOT NULL,
    [Quantity]     INT            NULL
);


GO

CREATE UNIQUE CLUSTERED INDEX [ClusteredIndex-20260717-141202]
    ON [Mondelez].[Products_Promotion]([ProductCode] ASC, [ProductCode2] ASC);


GO

