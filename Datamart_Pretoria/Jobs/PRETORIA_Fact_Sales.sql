/*==================================================================================================
  Job     : PRETORIA Fact Sales
  Que hace: carga de noche de Datamart_Pretoria desde DW_PRT.dw
              1. sp_Update_AllDimensions -> todas las dimensiones (log en DimXProcessETL)
              2. sp_Update_Fact_Sales    -> mes anterior
              3. sp_Update_Fact_Sales    -> mes actual
  Horario : 04:45 y 23:45. Lee lo que dejo DW_PRT Tables Monthly a las 02:30 y a las 15:30. La corrida
            de las 04:45 es antes de las 06:00, asi que AllDimensions agrega el dia nuevo en DimDates.
  Notas   : la venta se fecha con el dia del pedido; recargar el mes anterior recoge las facturas
            de pedidos del mes pasado. Un periodo sin datos en dw solo avisa.
  Uso     : ejecutar en RBI. Se puede volver a ejecutar: borra el job con este nombre (y su
            historial) y lo crea de nuevo.
==================================================================================================*/
USE msdb;
GO

SET XACT_ABORT ON;
BEGIN TRANSACTION;

DECLARE @Job   sysname = N'PRETORIA Fact Sales',
        @JobId uniqueidentifier;

IF EXISTS (SELECT 1 FROM msdb.dbo.sysjobs WHERE name = @Job)
    EXEC msdb.dbo.sp_delete_job @job_name = @Job, @delete_unused_schedule = 1;

EXEC msdb.dbo.sp_add_job
    @job_name         = @Job,
    @enabled          = 1,
    @description      = N'Pretoria: dimensiones y Fact_Sales (mes anterior y actual) en Datamart_Pretoria. Corre despues de DW_PRT Tables Monthly.',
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
    @step_name         = N'Execute Fact_Sales Prev',
    @subsystem         = N'TSQL',
    @database_name     = N'Datamart_Pretoria',
    @command           = N'DECLARE @PreviousPeriod char(6) = CONVERT(char(6), DATEADD(month, -1, GETDATE()), 112);

EXEC dbo.sp_Update_Fact_Sales @PreviousPeriod;',
    @on_success_action = 3,
    @on_fail_action    = 2;

EXEC msdb.dbo.sp_add_jobstep
    @job_id            = @JobId,
    @step_id           = 3,
    @step_name         = N'Execute Fact_Sales Curr',
    @subsystem         = N'TSQL',
    @database_name     = N'Datamart_Pretoria',
    @command           = N'DECLARE @CurrentPeriod char(6) = CONVERT(char(6), GETDATE(), 112);

EXEC dbo.sp_Update_Fact_Sales @CurrentPeriod;',
    @on_success_action = 1,   -- termina con exito
    @on_fail_action    = 2;

EXEC msdb.dbo.sp_add_jobschedule
    @job_id            = @JobId,
    @name              = N'PRETORIA Sales 23:45',
    @enabled           = 1,
    @freq_type         = 4,      -- diario
    @freq_interval     = 1,
    @freq_subday_type  = 1,      -- una vez
    @active_start_time = 234500;

EXEC msdb.dbo.sp_add_jobschedule
    @job_id            = @JobId,
    @name              = N'PRETORIA Sales 04:45',
    @enabled           = 1,
    @freq_type         = 4,
    @freq_interval     = 1,
    @freq_subday_type  = 1,
    @active_start_time = 44500;

EXEC msdb.dbo.sp_add_jobserver @job_id = @JobId, @server_name = N'(local)';

COMMIT TRANSACTION;
GO
