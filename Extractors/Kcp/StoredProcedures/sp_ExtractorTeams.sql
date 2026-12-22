CREATE procedure [Kcp].[sp_ExtractorTeams]

AS

BEGIN

    delete from Kcp.Extractor_Teams

    ;with 
        dt as (
        select distinct COD_MESA_SO, MESA_SO 
        from Kcp.Extractor_Sale
    ), dr as (
        select 
            FECHA_ENVIO = convert(varchar, getdate(), 103),
            *,
            'ACTIVO' ESTADO_MESA_SO
        from dt
    )
    insert into Kcp.Extractor_Teams
    select * from dr

    delete from Kcp.Extractor_Teams where COD_MESA_SO = 'COD_MESA_SO'

    insert into Kcp.Extractor_Teams
    select 
        'FECHA_ENVIO'
        ,'COD_MESA_SO'
        ,'MESA_SO'
        ,'ESTADO_MESA_SO'



END

GO

