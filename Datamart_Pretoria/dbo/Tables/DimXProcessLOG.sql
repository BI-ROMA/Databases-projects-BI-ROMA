CREATE TABLE [dbo].[DimXProcessLOG] (
    [IdLog]       BIGINT           IDENTITY (1, 1) NOT NULL,
    [TableName]   [sysname]        NOT NULL,
    [RecordId]    NVARCHAR (100)   NOT NULL,
    [LogDate]     DATETIME2 (3)    DEFAULT (sysdatetime()) NOT NULL,
    [UserName]    NVARCHAR (128)   DEFAULT (original_login()) NOT NULL,
    [ProgramName] NVARCHAR (128)   DEFAULT (app_name()) NULL,
    [OldData]     NVARCHAR (MAX)   NULL,
    [NewData]     NVARCHAR (MAX)   NULL,
    [RunId]       UNIQUEIDENTIFIER NULL,
    [Changes]     NVARCHAR (MAX)   NULL,
    PRIMARY KEY CLUSTERED ([IdLog] ASC)
);
GO

CREATE NONCLUSTERED INDEX [IX_DimXProcessLOG_Run]
    ON [dbo].[DimXProcessLOG]([RunId] ASC, [TableName] ASC, [RecordId] ASC);
GO

CREATE NONCLUSTERED INDEX [IX_DimXProcessLOG_Record]
    ON [dbo].[DimXProcessLOG]([TableName] ASC, [RecordId] ASC, [LogDate] ASC);
GO

CREATE NONCLUSTERED INDEX [IX_DimXProcessLOG_LogDate]
    ON [dbo].[DimXProcessLOG]([LogDate] ASC)
    INCLUDE([TableName]);
GO
