CREATE procedure [Romex].[sp_ExtractorPortfolios]

AS

BEGIN

    delete from Romex.Extractor_Portfolios

    ;with 
        dt as (
        select distinct COD_RUTA_SO, RUTA_SO 
        from Romex.Extractor_Sale
    ), dr as (
        select 
            FECHA_ENVIO = convert(varchar, getdate(), 103),
            *,
            'ACTIVO' ESTADO_RUTA_SO
        from dt
    )
    insert into Romex.Extractor_Portfolios
    select * from dr

    insert into Romex.Extractor_Portfolios 
    SELECT 
       'FECHA_ENVIO'
      ,'COD_RUTA_SO'
      ,'RUTA_SO'
      ,'ESTADO_RUTA_SO'

END

GO

