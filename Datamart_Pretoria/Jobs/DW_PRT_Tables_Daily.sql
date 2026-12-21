/*==================================================================================================
  Job     : DW_PRT Tables Daily
  Que hace: carga de dia de DW_PRT desde DW_PRT.goal (Airbyte sincroniza pedidos cada 30 min)
              1. dw.sp_Update_Stock  -> foto del stock de hoy (cada corrida la reemplaza)
              2. dw.sp_Update_Orders -> pedidos del mes anterior y del mes actual
  Horario : cada 30 min de 06:10 a 21:40. Termina antes de la sincronizacion de las 22:00.
  Sigue   : PRETORIA Fact Orders & Stock, 5 minutos despues.
  Uso     : ejecutar en RBI. Se puede volver a ejecutar: borra el job con este nombre (y su
            historial) y lo crea de nuevo.
==================================================================================================*/
USE msdb;
GO

SET XACT_ABORT ON;
BEGIN TRANSACTION;

DECLARE @Job   sysname = N'DW_PRT Tables Daily',
        @JobId uniqueidentifier;

IF EXISTS (SELECT 1 FROM msdb.dbo.sysjobs WHERE name = @Job)
    EXEC msdb.dbo.sp_delete_job @job_name = @Job, @delete_unused_schedule = 1;

EXEC msdb.dbo.sp_add_job
    @job_name         = @Job,
    @enabled          = 1,
    @description      = N'Pretoria: stock de hoy y pedidos (mes anterior y actual) de goal a DW_PRT.dw. Lo sigue PRETORIA Fact Orders & Stock.',
    @category_name    = N'[Uncategorized (Local)]',
    @owner_login_name = N'DSROMASAC\r_mejia',
    @job_id           = @JobId OUTPUT;

EXEC msdb.dbo.sp_add_jobstep
    @job_id            = @JobId,
    @step_id           = 1,
    @step_name         = N'Exec DW_PRT -> Update Stock',
    @subsystem         = N'TSQL',
    @database_name     = N'DW_PRT',
    @command           = N'EXEC dw.sp_Update_Stock;',
    @on_success_action = 3,   -- siguiente paso
    @on_fail_action    = 2;   -- termina con error

EXEC msdb.dbo.sp_add_jobstep
    @job_id            = @JobId,
    @step_id           = 2,
    @step_name         = N'Exec DW_PRT -> Update Orders',
    @subsystem         = N'TSQL',
    @database_name     = N'DW_PRT',
    @command           = N'DECLARE @PreviousPeriod char(6) = CONVERT(char(6), DATEADD(month, -1, GETDATE()), 112),
        @CurrentPeriod  char(6) = CONVERT(char(6), GETDATE(), 112);

EXEC dw.sp_Update_Orders @PreviousPeriod;
EXEC dw.sp_Update_Orders @CurrentPeriod;',
    @on_success_action = 1,   -- termina con exito
    @on_fail_action    = 2;

EXEC msdb.dbo.sp_add_jobschedule
    @job_id               = @JobId,
    @name                 = N'DW_PRT Daily every 30 min',
    @enabled              = 1,
    @freq_type            = 4,      -- diario
    @freq_interval        = 1,
    @freq_subday_type     = 4,      -- en minutos
    @freq_subday_interval = 30,
    @active_start_time    = 61000,  -- 06:10
    @active_end_time      = 214000; -- 21:40

EXEC msdb.dbo.sp_add_jobserver @job_id = @JobId, @server_name = N'(local)';

COMMIT TRANSACTION;
GO
