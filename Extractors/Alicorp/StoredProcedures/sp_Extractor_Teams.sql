CREATE procedure [Alicorp].[sp_Extractor_Teams]

AS

BEGIN

    delete from [Alicorp].Extractor_Teams

    ;with 
        dt as (
        select distinct COD_MESA_SO, MESA_SO 
        from [Alicorp].Extractor_Sale
    ), dr as (
        select 
            FECHA_ENVIO = convert(varchar, getdate(), 103),
            *,
            'ACTIVO' ESTADO_MESA_SO
        from dt
    )
    insert into [Alicorp].Extractor_Teams
    select * from dr

    delete from [Alicorp].Extractor_Teams where COD_MESA_SO = 'COD_MESA_SO'

    insert into [Alicorp].Extractor_Teams
    select 
        'FECHA_ENVIO'
        ,'COD_MESA_SO'
        ,'MESA_SO'
        ,'ESTADO_MESA_SO'



END

GO

