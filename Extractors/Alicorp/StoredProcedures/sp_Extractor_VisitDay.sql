CREATE procedure [Alicorp].[sp_Extractor_VisitDay]
as
begin

    delete from [Alicorp].Extractor_VisitDay


    ;with dt as (
        select distinct 
            visitdaycode COD_DIAVISITA_SO, 
            visitdayname DIAVISITA_SO
        from BI.Datamart_Roma.dbo.DimVisitDay
        where visitdayname <> ''
    )
    insert into [Alicorp].Extractor_VisitDay
    select
        convert(varchar, getdate(), 103) FECHA_ENVIO,
        *,
        'ACTIVO' ESTADO_DIAVISITA_SO
    from dt
    union all 
    select 
        convert(varchar, getdate(), 103),
        'SIN ASIGNAR',
        'SIN ASIGNAR',
        'ACTIVO'



    insert into [Alicorp].Extractor_VisitDay
    select 
        'FECHA_ENVIO'
        ,'COD_DIAVISITA_SO'
        ,'DIAVISITA_SO'
        ,'ESTADO_DIAVISITA_SO'





end

GO

