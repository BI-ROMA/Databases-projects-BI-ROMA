CREATE procedure [Romex].[sp_ExtractorSupervisors]
AS


BEGIN

    drop table if exists #Extractor_Supervisors

    ;with dt as (
        select distinct COD_SUPERVISOR_SO from Romex.Extractor_Sale
    )
    select 
        FECHA_ENVIO = CONVERT(varchar, GETDATE(), 103),
        COD_SUPERVISOR_SO =  a.SupervisorCode,
        SUPERVISOR_SO = a.SupervisorName,
        COD_JEFE_VENTA = b.ManagerCode,
        JEFE_VENTA = b.ManagerName,
        ESTADO_SUPERVISOR_SO = a.Active
    into #Extractor_Supervisors
    from BI.Datamart_Roma.dbo.DimSupervisors a
    inner join BI.Datamart_Roma.dbo.DimManagers b on a.IdManager = b.IdManager
    where exists (select * from dt where a.SupervisorCode = dt.COD_SUPERVISOR_SO)

    delete from Romex.Extractor_Supervisors


    insert into Romex.Extractor_Supervisors
    select
        'FECHA_ENVIO'
        ,'COD_SUPERVISOR_SO'
        ,'SUPERVISOR_SO'
        ,'COD_JEFE_VENTA'
        ,'JEFE_VENTA'
        ,'ESTADO_SUPERVISOR_SO'




    insert into Romex.Extractor_Supervisors
    select * from #Extractor_Supervisors

END

GO

