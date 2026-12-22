
CREATE procedure [Alicorp].[sp_Extractor_Supervisors]
AS


BEGIN



    drop table if exists #Extractor_Supervisors

    ;with dt as (
        select distinct COD_SUPERVISOR_SO from [Alicorp].Extractor_Sale
    )
    select 
        FECHA_ENVIO = CONVERT(varchar, GETDATE(), 103),
        COD_SUPERVISOR_SO =  a.SupervisorCode,
        SUPERVISOR_SO = a.SupervisorName,
        ESTADO_SUPERVISOR_SO = a.Active
    into #Extractor_Supervisors
    from BI.Datamart_Roma.dbo.DimSupervisors a
    where exists (select * from dt where a.SupervisorCode = dt.COD_SUPERVISOR_SO)

    delete from [Alicorp].Extractor_Supervisors


    insert into [Alicorp].Extractor_Supervisors
    select
        'FECHA_ENVIO'
        ,'COD_SUPERVISOR_SO'
        ,'SUPERVISOR_SO'
        ,'ESTADO_SUPERVISOR_SO'




    insert into [Alicorp].Extractor_Supervisors
    select * from #Extractor_Supervisors

END

GO

