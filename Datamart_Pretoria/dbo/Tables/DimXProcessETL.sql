CREATE TABLE [dbo].[DimXProcessETL] (
    [IdLog]        BIGINT           IDENTITY (1, 1) NOT NULL,
    [RunId]        UNIQUEIDENTIFIER NOT NULL,
    [Orchestrator] [sysname]        NOT NULL,
    [StepNumber]   INT              NOT NULL,
    [StepName]     [sysname]        NOT NULL,
    [Period]       CHAR (6)         NULL,
    [StartedAt]    DATETIME2 (3)    NOT NULL,
    [FinishedAt]   DATETIME2 (3)    NULL,
    [DurationMs]   AS               (datediff(millisecond,[StartedAt],[FinishedAt])),
    [Status]       VARCHAR (10)     NOT NULL,
    [ErrorNumber]  INT              NULL,
    [ErrorMessage] NVARCHAR (4000)  NULL,
    [HostName]     [sysname]        NULL,
    [LoginName]    [sysname]        NULL
);
GO

ALTER TABLE [dbo].[DimXProcessETL]
    ADD CONSTRAINT [PK_ETL_Log] PRIMARY KEY CLUSTERED ([IdLog] ASC);
GO

CREATE NONCLUSTERED INDEX [IX_ETL_Log_Run]
    ON [dbo].[DimXProcessETL]([RunId] ASC, [StepNumber] ASC);
GO

CREATE NONCLUSTERED INDEX [IX_ETL_Log_StartedAt]
    ON [dbo].[DimXProcessETL]([StartedAt] DESC)
    INCLUDE([Status], [StepName]);
GO

