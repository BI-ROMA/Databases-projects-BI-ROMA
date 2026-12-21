CREATE TABLE [dbo].[DimPromotions] (
    [IdPromotion]     INT             IDENTITY (0, 1) NOT NULL,
    [PromotionCode]   VARCHAR (50)    NOT NULL,
    [PromotionName]   VARCHAR (150)   NULL,
    [PromotionType]   VARCHAR (20)    NULL,
    [DiscountPercent] DECIMAL (18, 2) NULL,
    [CreateDate]      DATETIME        NULL,
    [UpdateDate]      DATETIME        NULL,
    [IsActive]        CHAR (1)        NULL
);
GO

CREATE UNIQUE NONCLUSTERED INDEX [PK_DimPromotions_PromotionCode]
    ON [dbo].[DimPromotions]([PromotionCode] ASC);
GO

ALTER TABLE [dbo].[DimPromotions]
    ADD CONSTRAINT [DF_DimPromotions_CreateDate] DEFAULT (getdate()) FOR [CreateDate];
GO

ALTER TABLE [dbo].[DimPromotions]
    ADD CONSTRAINT [PK_DimPromotions] PRIMARY KEY CLUSTERED ([IdPromotion] ASC);
GO
