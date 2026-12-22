/*==================================================================================================
  prt_alicorp.sp_Extractor_Customers
  Que hace: arma el archivo de clientes de Alicorp de Pretoria (formato de Alicorp.Extractor_Customers de
            Roma): fila de titulos y una fila por cliente que aparece en prt_alicorp.Extractor_Sale.
  Origen  : prt_alicorp.Extractor_Sale (sin su fila de titulos) y BI.Datamart_Pretoria.dbo.DimCustomers,
            DimIDTypes, DimBusinessType, DimUbigeos y DimChannels.
  Reglas  : - Correr despues de sp_Extractor_Sales.
            - Canal = el de la ultima venta del cliente en el archivo de ventas (LISTA_PRECIO), con su codigo
              de DimChannels.
            - Direccion, latitud, longitud, telefono, correo, subcanal y transportista: 'SIN ASIGNAR'
              (DimCustomers de Pretoria no los tiene; decision del usuario).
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

    SELECT
        c.CustomerCode, c.CustomerName, c.IDNumber, c.IsActive,
        it.IDTypeCode, it.IDTypeName,
        bt.BusinessTypeCode, bt.BusinessTypeName,
        u.DepartamentCode, u.DepartamentName, u.ProvinceCode, u.ProvinceName, u.DistrictCode, u.DistrictName
    INTO #d
    FROM BI.Datamart_Pretoria.dbo.DimCustomers c
    LEFT JOIN BI.Datamart_Pretoria.dbo.DimIDTypes      it ON it.IdIDType       = c.IdIDType
    LEFT JOIN BI.Datamart_Pretoria.dbo.DimBusinessType bt ON bt.IdBusinessType = c.IdBusinessType
    LEFT JOIN BI.Datamart_Pretoria.dbo.DimUbigeos      u  ON u.IdUbigeo        = c.IdUbigeo;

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
            ch.ChannelCode,
            c.ChannelName,
            'SIN ASIGNAR',
            'SIN ASIGNAR',
            d.BusinessTypeCode,
            d.BusinessTypeName,
            'PER',
            'PERU',
            d.DepartamentCode,
            d.DepartamentName,
            d.ProvinceCode,
            d.ProvinceName,
            d.DistrictCode,
            d.DistrictName,
            'SIN ASIGNAR',
            IIF(d.IsActive = 'A', 'ACTIVO', 'INACTIVO'),
            'SIN ASIGNAR',
            'SIN ASIGNAR',
            'SIN ASIGNAR',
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

