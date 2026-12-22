CREATE procedure [Kcp].[sp_ExtractorZones]

AS

BEGIN

    delete from Kcp.Extractor_Zones

    ;with 
        dt as (
        select distinct COD_ZONA_SO, ZONA_SO 
        from Kcp.Extractor_Sale
    ), dr as (
        select 
            FECHA_ENVIO = convert(varchar, getdate(), 103),
            *,
            'ACTIVO' ESTADO_ZONA_SO
        from dt
    )
    insert into Kcp.Extractor_Zones
    select * from dr

    delete from Kcp.Extractor_Zones where COD_ZONA_SO = 'COD_ZONA_SO'

    insert into Kcp.Extractor_Zones
    select
     'FECHA_ENVIO'
    ,'COD_ZONA_SO'
    ,'ZONA_SO'
    ,'ESTADO_ZONA_SO'



END

GO

