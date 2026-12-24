/*==================================================================================================
  prt_alicorp.sp_Extractor_Customers
  Que hace: arma el archivo de clientes de Alicorp de Pretoria (formato de Alicorp.Extractor_Customers de
            Roma): fila de titulos y una fila por cliente que aparece en prt_alicorp.Extractor_Sale.
  Origen  : prt_alicorp.Extractor_Sale (sin su fila de titulos) y BI.Datamart_Pretoria.dbo.DimCustomers,
            DimIDTypes, DimBusinessType, DimUbigeos y DimChannels.
  Reglas  : - Correr despues de sp_Extractor_Sales.
            - Canal = el de la ultima venta del cliente en el archivo de ventas (LISTA_PRECIO), con su codigo
              de DimChannels.
            - DimCustomers tiene una fila por cliente y direccion: se usa una por cliente, la activa de
              menor codigo de domicilio (la 001).
            - Direccion (sin ';', como Roma), latitud, longitud (7 decimales) y telefono salen de esa
              fila; si no los tiene, 'SIN ASIGNAR' (latitud y longitud, '0', como Roma).
            - Columnas, largos y nulos iguales a Alicorp.Extractor_Customers (el envio es un paquete SSIS):
              canal y giro se cortan a 50, y lo que va a una columna NOT NULL sin dato sale 'SIN ASIGNAR'.
            - Correo, subcanal y transportista: 'SIN ASIGNAR' (decision del usuario).
            - COD_GIRO_NEGOCIO = BusinessTypeCode (en Roma eran las 3 primeras letras del nombre).
            - ESTADO_CLIENTE_SO = 'ACTIVO' o 'INACTIVO' segun DimCustomers.IsActive.
            - TRUNCATE, titulos y datos en una transaccion. Si el archivo de ventas no tiene clientes,
              avisa (nivel 10) y deja la tabla como estaba.
  Uso     : EXEC prt_alicorp.sp_Extractor_Customers;   -- normalmente lo llama prt_alicorp.sp_Extractor_All
==================================================================================================*/
CREATE PROCEDURE [prt_alicorp].[sp_Extractor_Customers]
AS
BEGIN
    SET NOCOUNT, XACT_ABORT ON;

    DECLARE @SendDate nvarchar(10) = CONVERT(nvarchar(10), GETDATE(), 103),
            @Rows     int;

    DROP TABLE IF EXISTS #c, #ch, #d;

    -- Clientes del archivo de ventas, con el canal de su ultima venta
    SELECT x.CustomerCode, x.ChannelName
    INTO #c
    FROM (
        SELECT e.COD_CLIENTE_SO AS CustomerCode,
               e.LISTA_PRECIO   AS ChannelName,
               ROW_NUMBER() OVER (PARTITION BY e.COD_CLIENTE_SO
                                  ORDER BY TRY_CONVERT(date, e.FECHA_DOCUMENTO_VENTA, 103) DESC,
                                           e.SERIE_DOCUMENTO DESC, e.NUMERO_DOCUMENTO DESC) AS RowNum
        FROM prt_alicorp.Extractor_Sale e
        WHERE e.FECHA_ENVIO <> 'FECHA_ENVIO'
          AND e.COD_CLIENTE_SO IS NOT NULL
    ) x
    WHERE x.RowNum = 1;

    SET @Rows = @@ROWCOUNT;

    IF @Rows = 0
    BEGIN
        RAISERROR('prt_alicorp.sp_Extractor_Customers: prt_alicorp.Extractor_Sale no tiene clientes; la tabla queda como estaba.', 10, 1) WITH NOWAIT;
        RETURN;
    END;

    SELECT ch.ChannelCode, ch.ChannelName
    INTO #ch
    FROM BI.Datamart_Pretoria.dbo.DimChannels ch;

    -- Una fila por cliente: la de su direccion activa de menor codigo (la 001)
    SELECT
        c.CustomerCode, c.CustomerName, c.IDNumber, c.IsActive,
        c.AddressName, c.Latitude, c.Longitude, c.Phone,
        it.IDTypeCode, it.IDTypeName,
        bt.BusinessTypeCode, bt.BusinessTypeName,
        u.DepartamentCode, u.DepartamentName, u.ProvinceCode, u.ProvinceName, u.DistrictCode, u.DistrictName
    INTO #d
    FROM (
        SELECT dc.*,
               ROW_NUMBER() OVER (PARTITION BY dc.CustomerCode
                                  ORDER BY CASE WHEN dc.IsActive = 'A' THEN 0 ELSE 1 END, dc.AddressCode) AS RowNum
        FROM BI.Datamart_Pretoria.dbo.DimCustomers dc
    ) c
    LEFT JOIN BI.Datamart_Pretoria.dbo.DimIDTypes      it ON it.IdIDType       = c.IdIDType
    LEFT JOIN BI.Datamart_Pretoria.dbo.DimBusinessType bt ON bt.IdBusinessType = c.IdBusinessType
    LEFT JOIN BI.Datamart_Pretoria.dbo.DimUbigeos      u  ON u.IdUbigeo        = c.IdUbigeo
    WHERE c.RowNum = 1;

    BEGIN TRANSACTION;

        TRUNCATE TABLE prt_alicorp.Extractor_Customers;

        INSERT INTO prt_alicorp.Extractor_Customers (
            FECHA_ENVIO, COD_CLIENTE_SO, CLIENTE_SO, COMERCIAL_CLIENTE_SO, COD_TIPO_IDENTIFICACION,
            TIPO_IDENTIFICACION, NRO_IDENTIFICACION, COD_CANAL_SO, CANAL_SO, COD_SUBCANAL_SO, SUBCANAL_SO,
            COD_GIRO_NEGOCIO, GIRO_NEGOCIO, COD_PAIS, PAIS, COD_DEPARTAMENTO, DEPARTAMENTO, COD_PROVINCIA,
            PROVINCIA, COD_DISTRITO, DISTRITO, DIRECCION, ESTADO_CLIENTE_SO, LATITUD, LONGITUD,
            TELEFONO_CLIENTE, CORREO_CLIENTE, COD_TRANSPORTISTA, TRANSPORTISTA)
        VALUES (
            'FECHA_ENVIO', 'COD_CLIENTE_SO', 'CLIENTE_SO', 'COMERCIAL_CLIENTE_SO', 'COD_TIPO_IDENTIFICACION',
            'TIPO_IDENTIFICACION', 'NRO_IDENTIFICACION', 'COD_CANAL_SO', 'CANAL_SO', 'COD_SUBCANAL_SO', 'SUBCANAL_SO',
            'COD_GIRO_NEGOCIO', 'GIRO_NEGOCIO', 'COD_PAIS', 'PAIS', 'COD_DEPARTAMENTO', 'DEPARTAMENTO', 'COD_PROVINCIA',
            'PROVINCIA', 'COD_DISTRITO', 'DISTRITO', 'DIRECCION', 'ESTADO_CLIENTE_SO', 'LATITUD', 'LONGITUD',
            'TELEFONO_CLIENTE', 'CORREO_CLIENTE', 'COD_TRANSPORTISTA', 'TRANSPORTISTA');

        INSERT INTO prt_alicorp.Extractor_Customers (
            FECHA_ENVIO, COD_CLIENTE_SO, CLIENTE_SO, COMERCIAL_CLIENTE_SO, COD_TIPO_IDENTIFICACION,
            TIPO_IDENTIFICACION, NRO_IDENTIFICACION, COD_CANAL_SO, CANAL_SO, COD_SUBCANAL_SO, SUBCANAL_SO,
            COD_GIRO_NEGOCIO, GIRO_NEGOCIO, COD_PAIS, PAIS, COD_DEPARTAMENTO, DEPARTAMENTO, COD_PROVINCIA,
            PROVINCIA, COD_DISTRITO, DISTRITO, DIRECCION, ESTADO_CLIENTE_SO, LATITUD, LONGITUD,
            TELEFONO_CLIENTE, CORREO_CLIENTE, COD_TRANSPORTISTA, TRANSPORTISTA)
        SELECT
            @SendDate,
            c.CustomerCode,
            d.CustomerName,
            'SIN ASIGNAR',
            d.IDTypeCode,
            d.IDTypeName,
            d.IDNumber,
            ISNULL(ch.ChannelCode, 'SIN ASIGNAR'),
            ISNULL(LEFT(c.ChannelName, 50), 'SIN ASIGNAR'),
            'SIN ASIGNAR',
            'SIN ASIGNAR',
            d.BusinessTypeCode,
            ISNULL(LEFT(d.BusinessTypeName, 50), 'SIN ASIGNAR'),
            'PER',
            'PERU',
            COALESCE(d.DepartamentCode, 'SIN ASIGNAR'),   -- COALESCE: el codigo es CHAR(2) e ISNULL lo cortaria
            ISNULL(d.DepartamentName, 'SIN ASIGNAR'),
            COALESCE(d.ProvinceCode, 'SIN ASIGNAR'),
            ISNULL(d.ProvinceName, 'SIN ASIGNAR'),
            COALESCE(d.DistrictCode, 'SIN ASIGNAR'),
            ISNULL(d.DistrictName, 'SIN ASIGNAR'),
            ISNULL(NULLIF(REPLACE(d.AddressName, ';', ''), ''), 'SIN ASIGNAR'),
            IIF(d.IsActive = 'A', 'ACTIVO', 'INACTIVO'),
            ISNULL(CONVERT(nvarchar(50), TRY_CONVERT(decimal(11, 7), d.Latitude)), '0'),
            ISNULL(CONVERT(nvarchar(50), TRY_CONVERT(decimal(11, 7), d.Longitude)), '0'),
            ISNULL(d.Phone, 'SIN ASIGNAR'),
            'SIN ASIGNAR',
            'SIN ASIGNAR',
            'SIN ASIGNAR'
        FROM #c c
        LEFT JOIN #d  d  ON d.CustomerCode COLLATE DATABASE_DEFAULT = c.CustomerCode
        LEFT JOIN #ch ch ON ch.ChannelName COLLATE DATABASE_DEFAULT = c.ChannelName
        ORDER BY c.CustomerCode;

    COMMIT TRANSACTION;

    PRINT CONCAT('prt_alicorp.Extractor_Customers: ', @Rows, ' clientes.');
END

GO

