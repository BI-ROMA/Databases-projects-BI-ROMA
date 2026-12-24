/*==================================================================================================
  prt_alicorp.sp_Extractor_Sellers
  Que hace: arma el archivo de vendedores de Alicorp de Pretoria (formato de Alicorp.Extractor_Sellers de
            Roma): fila de titulos y una fila por vendedor que aparece en prt_alicorp.Extractor_Sale.
  Origen  : prt_alicorp.Extractor_Sale (sin su fila de titulos) y BI.Datamart_Pretoria.dbo.DimSellers,
            DimTeams y DimTeamGroups.
  Reglas  : - Correr despues de sp_Extractor_Sales.
            - FFVV = grupo de mesas (TeamGroupCode / TeamGroupName) de la mesa de la ultima venta del
              vendedor; codigo y nombre del mismo nivel (en Roma eran de niveles distintos).
            - ESTADO_VENDEDOR_SO = 'ACTIVO' o 'INACTIVO' segun DimSellers.IsActive. Telefono 'SIN ASIGNAR'.
            - Columnas, largos y nulos iguales a Alicorp.Extractor_Sellers (el envio es un paquete SSIS):
              FFVV_SO se corta a 50 y COD_FFVV_SO sin dato sale 'SIN ASIGNAR'.
            - TRUNCATE, titulos y datos en una transaccion. Sin vendedores, avisa (nivel 10) y no toca la tabla.
  Uso     : EXEC prt_alicorp.sp_Extractor_Sellers;   -- normalmente lo llama prt_alicorp.sp_Extractor_All
==================================================================================================*/
CREATE PROCEDURE [prt_alicorp].[sp_Extractor_Sellers]
AS
BEGIN
    SET NOCOUNT, XACT_ABORT ON;

    DECLARE @SendDate nvarchar(10) = CONVERT(nvarchar(10), GETDATE(), 103),
            @Rows     int;

    DROP TABLE IF EXISTS #v, #sl, #t;

    -- Vendedores del archivo de ventas, con la mesa de su ultima venta
    SELECT x.SellerCode, x.TeamCode
    INTO #v
    FROM (
        SELECT e.COD_VENDEDOR_SO AS SellerCode,
               e.COD_MESA_SO     AS TeamCode,
               ROW_NUMBER() OVER (PARTITION BY e.COD_VENDEDOR_SO
                                  ORDER BY TRY_CONVERT(date, e.FECHA_DOCUMENTO_VENTA, 103) DESC,
                                           e.SERIE_DOCUMENTO DESC, e.NUMERO_DOCUMENTO DESC) AS RowNum
        FROM prt_alicorp.Extractor_Sale e
        WHERE e.FECHA_ENVIO <> 'FECHA_ENVIO'
          AND e.COD_VENDEDOR_SO IS NOT NULL
    ) x
    WHERE x.RowNum = 1;

    SET @Rows = @@ROWCOUNT;

    IF @Rows = 0
    BEGIN
        RAISERROR('prt_alicorp.sp_Extractor_Sellers: prt_alicorp.Extractor_Sale no tiene vendedores; la tabla queda como estaba.', 10, 1) WITH NOWAIT;
        RETURN;
    END;

    SELECT s.SellerCode, s.SellerName, s.IDNumber, s.IsActive
    INTO #sl
    FROM BI.Datamart_Pretoria.dbo.DimSellers s;

    SELECT t.TeamCode, tg.TeamGroupCode, tg.TeamGroupName
    INTO #t
    FROM BI.Datamart_Pretoria.dbo.DimTeams t
    LEFT JOIN BI.Datamart_Pretoria.dbo.DimTeamGroups tg ON tg.IdTeamGroup = t.IdTeamGroup;

    BEGIN TRANSACTION;

        TRUNCATE TABLE prt_alicorp.Extractor_Sellers;

        INSERT INTO prt_alicorp.Extractor_Sellers (
            FECHA_ENVIO, COD_VENDEDOR_SO, VENDEDOR_SO, DNI_VENDEDOR_SO, COD_FFVV_SO, FFVV_SO,
            ESTADO_VENDEDOR_SO, TELEFONO_VENDEDOR)
        VALUES (
            'FECHA_ENVIO', 'COD_VENDEDOR_SO', 'VENDEDOR_SO', 'DNI_VENDEDOR_SO', 'COD_FFVV_SO', 'FFVV_SO',
            'ESTADO_VENDEDOR_SO', 'TELEFONO_VENDEDOR');

        INSERT INTO prt_alicorp.Extractor_Sellers (
            FECHA_ENVIO, COD_VENDEDOR_SO, VENDEDOR_SO, DNI_VENDEDOR_SO, COD_FFVV_SO, FFVV_SO,
            ESTADO_VENDEDOR_SO, TELEFONO_VENDEDOR)
        SELECT
            @SendDate,
            v.SellerCode,
            s.SellerName,
            s.IDNumber,
            ISNULL(t.TeamGroupCode, 'SIN ASIGNAR'),
            LEFT(t.TeamGroupName, 50),
            IIF(s.IsActive = 'A', 'ACTIVO', 'INACTIVO'),
            'SIN ASIGNAR'
        FROM #v v
        LEFT JOIN #sl s ON s.SellerCode = TRY_CONVERT(int, v.SellerCode)
        LEFT JOIN #t  t ON t.TeamCode COLLATE DATABASE_DEFAULT = v.TeamCode
        ORDER BY TRY_CONVERT(int, v.SellerCode);

    COMMIT TRANSACTION;

    PRINT CONCAT('prt_alicorp.Extractor_Sellers: ', @Rows, ' vendedores.');
END

GO

