CREATE TABLE [dbo].[DimOrders] (
    [IdOrder]                INT           IDENTITY (0, 1) NOT NULL,
    [OrderCode]              VARCHAR (50)  NOT NULL,
    [OrderType]              VARCHAR (20)  NULL,
    [OrderStatus]            VARCHAR (30)  NULL,
    [OrderSource]            VARCHAR (20)  NULL,
    [OrderDate]              DATE          NULL,
    [DeliveryDate]           DATE          NULL,
    [CancellationReasonCode] VARCHAR (50)  NULL,
    [CancellationReason]     VARCHAR (250) NULL,
    [CancelledDate]          DATE          NULL,
    [IsActive]               CHAR (1)      NULL,
    [CreateDate]             DATETIME      NULL,
    [UpdateDate]             DATETIME      NULL
);
GO

CREATE UNIQUE NONCLUSTERED INDEX [PK_DimOrders_OrderCode]
    ON [dbo].[DimOrders]([OrderCode] ASC);
GO

ALTER TABLE [dbo].[DimOrders]
    ADD CONSTRAINT [DF_DimOrders_CreateDate] DEFAULT (getdate()) FOR [CreateDate];
GO

ALTER TABLE [dbo].[DimOrders]
    ADD CONSTRAINT [PK_DimOrders] PRIMARY KEY CLUSTERED ([IdOrder] ASC);
GO

ALTER TABLE [dbo].[DimOrders]
    ADD CONSTRAINT [CK_DimOrders_IsActive] CHECK ([IsActive] IS NOT NULL AND ([IsActive]='I' OR [IsActive]='A'));
GO
