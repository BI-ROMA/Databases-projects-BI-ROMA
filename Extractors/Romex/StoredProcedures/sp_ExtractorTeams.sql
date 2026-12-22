CREATE procedure [Romex].[sp_ExtractorTeams]

AS

BEGIN

    delete from Romex.Extractor_Teams

    ;with 
        dt as (
        select distinct COD_MESA_SO, MESA_SO 
        from Romex.Extractor_Sale
    ), dr as (
        select 
            FECHA_ENVIO = convert(varchar, getdate(), 103),
            *,
            'ACTIVO' ESTADO_MESA_SO
        from dt
    )
    insert into Romex.Extractor_Teams
    select * from dr

    delete from Romex.Extractor_Teams where COD_MESA_SO = 'COD_MESA_SO'

    insert into Romex.Extractor_Teams
    select 
        'FECHA_ENVIO'
        ,'COD_MESA_SO'
        ,'MESA_SO'
        ,'ESTADO_MESA_SO'



END

GO

