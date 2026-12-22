CREATE TABLE [Mondelez].[Products_Unit] (
    [ProductCodeX]     NVARCHAR (50)   COLLATE SQL_Latin1_General_CP850_CI_AS NOT NULL,
    [ProductName]      NVARCHAR (50)   COLLATE SQL_Latin1_General_CP850_CI_AS NOT NULL,
    [UnitMax]          NVARCHAR (50)   COLLATE SQL_Latin1_General_CP850_CI_AS NOT NULL,
    [PiecesUnitMin]    SMALLINT        NOT NULL,
    [UnitMin]          NVARCHAR (50)   COLLATE SQL_Latin1_General_CP850_CI_AS NOT NULL,
    [PiecesSubUnitMin] SMALLINT        NOT NULL,
    [SubUnitMin]       NVARCHAR (50)   COLLATE SQL_Latin1_General_CP850_CI_AS NOT NULL,
    [PiecesxUnit]      SMALLINT        NULL,
    [UnitCost]         DECIMAL (18, 4) NULL,
    [SubUnitCost]      DECIMAL (18, 4) NULL,
    [UnitWeight]       DECIMAL (18, 4) NULL,
    [SubUnitWeight]    DECIMAL (18, 4) NULL,
    [ProductCode]      VARCHAR (50)    NULL
);


GO

CREATE UNIQUE CLUSTERED INDEX [ClusteredIndex-20260709-152732]
    ON [Mondelez].[Products_Unit]([ProductCodeX] ASC, [ProductCode] ASC);


GO

