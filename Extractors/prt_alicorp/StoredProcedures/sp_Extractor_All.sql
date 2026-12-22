/*==================================================================================================
  prt_alicorp.sp_Extractor_All
  Que hace: arma los 11 archivos de Alicorp de Pretoria en el orden correcto. Es lo que se programa
            (diario a las 23:00, lo programa el usuario fuera de este proyecto).
  Origen  : BI.Datamart_Pretoria (servidor vinculado BI = RBI), a traves de cada SP.
  Reglas  : - Primero ventas y stock (leen los hechos de Pretoria); despues los maestros, que salen de lo
              que quedo en prt_alicorp.Extractor_Sale y Extractor_Stock.
            - Un error (p. ej. el servidor vinculado no responde) corta la cadena y el que lo llama ve el
              error; cada tabla que ya se armo queda completa, la que fallo queda como estaba.
            - Compras no se arma: Goal/Airbyte no trae compras.
            - A las 23:00 la venta del dia aun no esta en Pretoria (se carga a las 23:45): el archivo lleva
              la venta hasta la carga de las 04:45. El stock es la foto del dia (21:45).
  Uso     : EXEC prt_alicorp.sp_Extractor_All;
==================================================================================================*/
CREATE PROCEDURE [prt_alicorp].[sp_Extractor_All]
AS
BEGIN
    SET NOCOUNT, XACT_ABORT ON;

    EXEC prt_alicorp.sp_Extractor_Sales;
    EXEC prt_alicorp.sp_Extractor_Stock;

    EXEC prt_alicorp.sp_Extractor_Customers;
    EXEC prt_alicorp.sp_Extractor_Products;
    EXEC prt_alicorp.sp_Extractor_Sellers;
    EXEC prt_alicorp.sp_Extractor_Supervisors;
    EXEC prt_alicorp.sp_Extractor_Managers;
    EXEC prt_alicorp.sp_Extractor_Portfolios;
    EXEC prt_alicorp.sp_Extractor_Teams;
    EXEC prt_alicorp.sp_Extractor_Zones;
    EXEC prt_alicorp.sp_Extractor_VisitDay;
END

GO

