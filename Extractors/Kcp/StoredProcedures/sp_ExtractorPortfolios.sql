CREATE procedure [Kcp].[sp_ExtractorPortfolios]

AS

BEGIN

    delete from Kcp.Extractor_Portfolios

    ;with 
        dt as (
        select distinct COD_RUTA_SO, RUTA_SO 
        from Kcp.Extractor_Sale
    ), dr as (
        select 
            FECHA_ENVIO = convert(varchar, getdate(), 103),
            *,
            'ACTIVO' ESTADO_RUTA_SO
        from dt
    )
    insert into Kcp.Extractor_Portfolios
    select * from dr

    insert into Kcp.Extractor_Portfolios 
    SELECT 
       'FECHA_ENVIO'
      ,'COD_RUTA_SO'
      ,'RUTA_SO'
      ,'ESTADO_RUTA_SO'

END

GO

