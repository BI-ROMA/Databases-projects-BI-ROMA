/*==================================================================================================
  Job     : DW_PRT Tables Monthly
  Que hace: carga de noche de DW_PRT desde DW_PRT.goal
              1. dw.sp_Update_Sales -> ventas (facturas validas) del mes anterior y del mes actual
  Horario : 23:30 y 04:30. Airbyte sincroniza ventas con el cron 0 0 22,3 * * ? * (22:00 y 03:00);
            con estas horas se recogen ambas, sea el cron en hora de Peru o en UTC.
  Sigue   : PRETORIA Fact Sales, 15 minutos despues.
  Uso     : ejecutar en RBI. Se puede volver a ejecutar: borra el job con este nombre (y su
            historial) y lo crea de nuevo.
==================================================================================================*/
USE msdb;
GO

SET XACT_ABORT ON;
BEGIN TRANSACTION;

DECLARE @Job   sysname = N'DW_PRT Tables Monthly',
        @JobId uniqueidentifier;

IF EXISTS (SELECT 1 FROM msdb.dbo.sysjobs WHERE name = @Job)
    EXEC msdb.dbo.sp_delete_job @job_name = @Job, @delete_unused_schedule = 1;

EXEC msdb.dbo.sp_add_job
    @job_name         = @Job,
    @enabled          = 1,
    @description      = N'Pretoria: ventas (mes anterior y actual) de goal a DW_PRT.dw. Lo sigue PRETORIA Fact Sales.',
    @category_name    = N'[Uncategorized (Local)]',
    @owner_login_name = N'DSROMASAC\r_mejia',
    @job_id           = @JobId OUTPUT;

EXEC msdb.dbo.sp_add_jobstep
    @job_id            = @JobId,
    @step_id           = 1,
    @step_name         = N'Exec DW_PRT -> Update Sales',
    @subsystem         = N'TSQL',
    @database_name     = N'DW_PRT',
    @command           = N'DECLARE @PreviousPeriod char(6) = CONVERT(char(6), DATEADD(month, -1, GETDATE()), 112),
        @CurrentPeriod  char(6) = CONVERT(char(6), GETDATE(), 112);

EXEC dw.sp_Update_Sales @PreviousPeriod;
EXEC dw.sp_Update_Sales @CurrentPeriod;',
    @on_success_action = 1,   -- termina con exito
    @on_fail_action    = 2;   -- termina con error

EXEC msdb.dbo.sp_add_jobschedule
    @job_id            = @JobId,
    @name              = N'DW_PRT Monthly 23:30',
    @enabled           = 1,
    @freq_type         = 4,      -- diario
    @freq_interval     = 1,
    @freq_subday_type  = 1,      -- una vez
    @active_start_time = 233000;

EXEC msdb.dbo.sp_add_jobschedule
    @job_id            = @JobId,
    @name              = N'DW_PRT Monthly 04:30',
    @enabled           = 1,
    @freq_type         = 4,
    @freq_interval     = 1,
    @freq_subday_type  = 1,
    @active_start_time = 43000;

EXEC msdb.dbo.sp_add_jobserver @job_id = @JobId, @server_name = N'(local)';

COMMIT TRANSACTION;
GO
