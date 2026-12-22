CREATE procedure [Romex].[sp_ExtractorZones]

AS

BEGIN

    delete from Romex.Extractor_Zones

    ;with 
        dt as (
        select distinct COD_ZONA_SO, ZONA_SO 
        from Romex.Extractor_Sale
    ), dr as (
        select 
            FECHA_ENVIO = convert(varchar, getdate(), 103),
            *,
            'ACTIVO' ESTADO_ZONA_SO
        from dt
    )
    insert into Romex.Extractor_Zones
    select * from dr

    delete from Romex.Extractor_Zones where COD_ZONA_SO = 'COD_ZONA_SO'

    insert into Romex.Extractor_Zones
    select
     'FECHA_ENVIO'
    ,'COD_ZONA_SO'
    ,'ZONA_SO'
    ,'ESTADO_ZONA_SO'



END

GO

