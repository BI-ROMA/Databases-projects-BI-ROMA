/*==================================================================================================
  Job     : PRETORIA Fact Orders & Stock
  Que hace: carga de dia de Datamart_Pretoria desde DW_PRT.dw
              1. sp_Update_AllDimensions -> todas las dimensiones (log en DimXProcessETL)
              2. sp_Update_Fact_Orders   -> pedidos del mes anterior y del mes actual
              3. sp_Update_Fact_Stock    -> foto del stock de hoy
  Horario : cada 30 min de 06:15 a 21:45, 5 minutos despues de DW_PRT Tables Daily.
            La corrida de las 21:45 deja la foto de stock del dia.
  Notas   : Fact_Orders va antes que Fact_Stock porque llama a sp_Update_DimDates @Forzar = 1,
            asi la fecha de hoy ya existe cuando se carga el stock.
            Un periodo sin datos en dw solo avisa; Fact_Stock sin foto en dw.Stock hace fallar el job.
  Uso     : ejecutar en RBI. Se puede volver a ejecutar: borra el job con este nombre (y su
            historial) y lo crea de nuevo.
==================================================================================================*/
USE msdb;
GO

SET XACT_ABORT ON;
BEGIN TRANSACTION;

DECLARE @Job   sysname = N'PRETORIA Fact Orders & Stock',
        @JobId uniqueidentifier;

IF EXISTS (SELECT 1 FROM msdb.dbo.sysjobs WHERE name = @Job)
    EXEC msdb.dbo.sp_delete_job @job_name = @Job, @delete_unused_schedule = 1;

EXEC msdb.dbo.sp_add_job
    @job_name         = @Job,
    @enabled          = 1,
    @description      = N'Pretoria: dimensiones, Fact_Orders (mes anterior y actual) y Fact_Stock de hoy en Datamart_Pretoria. Corre despues de DW_PRT Tables Daily.',
    @category_name    = N'[Uncategorized (Local)]',
    @owner_login_name = N'DSROMASAC\r_mejia',
    @job_id           = @JobId OUTPUT;

EXEC msdb.dbo.sp_add_jobstep
    @job_id            = @JobId,
    @step_id           = 1,
    @step_name         = N'Execute AllDimensions',
    @subsystem         = N'TSQL',
    @database_name     = N'Datamart_Pretoria',
    @command           = N'EXEC dbo.sp_Update_AllDimensions;',
    @on_success_action = 3,   -- siguiente paso
    @on_fail_action    = 2;   -- termina con error

EXEC msdb.dbo.sp_add_jobstep
    @job_id            = @JobId,
    @step_id           = 2,
    @step_name         = N'Execute Fact_Orders',
    @subsystem         = N'TSQL',
    @database_name     = N'Datamart_Pretoria',
    @command           = N'DECLARE @PreviousPeriod char(6) = CONVERT(char(6), DATEADD(month, -1, GETDATE()), 112),
        @CurrentPeriod  char(6) = CONVERT(char(6), GETDATE(), 112);

EXEC dbo.sp_Update_Fact_Orders @PreviousPeriod;
EXEC dbo.sp_Update_Fact_Orders @CurrentPeriod;',
    @on_success_action = 3,
    @on_fail_action    = 2;

EXEC msdb.dbo.sp_add_jobstep
    @job_id            = @JobId,
    @step_id           = 3,
    @step_name         = N'Execute Fact_Stock',
    @subsystem         = N'TSQL',
    @database_name     = N'Datamart_Pretoria',
    @command           = N'EXEC dbo.sp_Update_Fact_Stock;',
    @on_success_action = 1,   -- termina con exito
    @on_fail_action    = 2;

EXEC msdb.dbo.sp_add_jobschedule
    @job_id               = @JobId,
    @name                 = N'PRETORIA Orders & Stock every 30 min',
    @enabled              = 1,
    @freq_type            = 4,      -- diario
    @freq_interval        = 1,
    @freq_subday_type     = 4,      -- en minutos
    @freq_subday_interval = 30,
    @active_start_time    = 61500,  -- 06:15
    @active_end_time      = 214500; -- 21:45

EXEC msdb.dbo.sp_add_jobserver @job_id = @JobId, @server_name = N'(local)';

COMMIT TRANSACTION;
GO
