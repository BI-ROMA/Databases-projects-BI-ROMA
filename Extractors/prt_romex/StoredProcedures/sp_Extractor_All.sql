/*==================================================================================================
  prt_romex.sp_Extractor_All
  Que hace: arma los 10 archivos de Romex de Pretoria en el orden correcto. Es lo que se programa
            (diario, lo programa el usuario fuera de este proyecto, como prt_alicorp).
  Origen  : BI.Datamart_Pretoria (servidor vinculado BI = RBI), a traves de cada SP.
  Reglas  : - Primero ventas y stock (leen los hechos de Pretoria); despues los maestros, que salen de lo
              que quedo en prt_romex.Extractor_Sale y Extractor_Stock.
            - Un error (p. ej. el servidor vinculado no responde) corta la cadena y el que lo llama ve el
              error; cada tabla que ya se armo queda completa, la que fallo queda como estaba.
            - Las mismas 10 tablas que Romex en Roma: sin compras ni jefes de venta (el jefe va en
              supervisores).
            - A las 23:00 la venta del dia aun no esta en Pretoria (se carga a las 23:45): el archivo lleva
              la venta hasta la carga de las 04:45. El stock es la foto del dia (21:45).
  Uso     : EXEC prt_romex.sp_Extractor_All;
==================================================================================================*/
CREATE PROCEDURE [prt_romex].[sp_Extractor_All]
AS
BEGIN
    SET NOCOUNT, XACT_ABORT ON;

    EXEC prt_romex.sp_Extractor_Sales;
    EXEC prt_romex.sp_Extractor_Stock;

    EXEC prt_romex.sp_Extractor_Customers;
    EXEC prt_romex.sp_Extractor_Products;
    EXEC prt_romex.sp_Extractor_Sellers;
    EXEC prt_romex.sp_Extractor_Supervisors;
    EXEC prt_romex.sp_Extractor_Portfolios;
    EXEC prt_romex.sp_Extractor_Teams;
    EXEC prt_romex.sp_Extractor_Zones;
    EXEC prt_romex.sp_Extractor_VisitDay;
END

GO
