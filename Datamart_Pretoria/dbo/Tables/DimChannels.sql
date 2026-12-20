CREATE TABLE [dbo].[DimChannels] (
    [IdChannel]   SMALLINT      IDENTITY (0, 1) NOT NULL,
    [ChannelCode] VARCHAR (20)  NOT NULL,
    [ChannelName] VARCHAR (100) NULL,
    [CreateDate]  DATETIME      NULL,
    [UpdateDate]  DATETIME      NULL,
    [IsActive]    CHAR (1)      NULL
);
GO

ALTER TABLE [dbo].[DimChannels]
    ADD CONSTRAINT [DF_DimChannels_CreateDate] DEFAULT (getdate()) FOR [CreateDate];
GO

ALTER TABLE [dbo].[DimChannels]
    ADD CONSTRAINT [DF_DimChannels_IsActive] DEFAULT ('I') FOR [IsActive];
GO

ALTER TABLE [dbo].[DimChannels]
    ADD CONSTRAINT [PK_DimChannels] PRIMARY KEY CLUSTERED ([IdChannel] ASC);
GO
