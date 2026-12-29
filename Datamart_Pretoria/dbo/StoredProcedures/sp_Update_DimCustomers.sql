/*==================================================================================================
  dbo.sp_Update_DimCustomers
  Origen  : DW_PRT.goal.business_partners (el cliente) y DW_PRT.goal.business_partner_addresses (sus
            direcciones de despacho, address_type = 'S'), solo company_id = 19 y status = 'A'
  Requiere: DimBusinessType y DimUbigeos ya cargadas, y DimIDTypes (tabla fija)
  Grano   : una fila por cliente y direccion de despacho, como Roma. CustomerCodeX = CustomerCode + '-'
            + AddressCode (CL0013765-001), como Goal escribe el cliente en pedidos y facturas. La
            direccion se cruza con el cliente por business_partner_id y lleva el codigo del cliente.
            El cliente sin direccion lleva una fila 001 sin datos de direccion (Roma usa 001 si SAP
            no trae la direccion por defecto).
  Fila 0  : 'SIN CLIENTE', con CustomerCode, AddressCode y CustomerCodeX en '-'
  Cliente : nombre, tipo, giro, documento, correo y fechas salen del cliente: son iguales en todas sus
            direcciones.
  Tipo    : CustomerType = 'Interno' si el codigo empieza con EM (empleados); 'Proveedor' si empieza
            con PM (Goal guarda a los proveedores con los clientes, grupo 44); 'Externo' en los demas.
            cube.DimCustomers no muestra a los proveedores salvo que tengan venta o pedidos.
  Doc.    : tax_id_type_id 1 = DNI, 2 = CE, 3 = RUC, igual que DimIDTypes; otro valor -> 0
  Direccion: AddressName sin saltos de linea. Latitude y Longitude salen de coordinates, que viene
            como [lat,lon,0] o como {"latitude":..,"longitude":..}; (0,0) -> NULL. Phone de la direccion.
            Si Goal trae dos direcciones activas con el mismo cliente y codigo, se usa la de mayor id
            y se avisa (nivel 10).
  Ubigeo  : el de la direccion (ubigeo_code contra DimUbigeos.UbigeoCode). Si no lo trae, el distrito
            del ultimo pedido a esa direccion que lo trae (mayor order_date y, si empatan, mayor id),
            cruzado por nombre de departamento, provincia y distrito sin distinguir tildes. Si no,
            el de la direccion 001 del mismo cliente. Si no, 0 'SIN UBIGEO'.
  Estado  : 'A' lo que viene hoy de Goal; lo que deja de venir (cliente o direccion) queda en 'I'.
  Sin origen en Goal todavia: linea de credito. El canal y la sede salen de la cartera, no del cliente.
  Fechas  : CreateDate y UpdateDate son created_at y updated_at del cliente en Goal
==================================================================================================*/
CREATE PROCEDURE [dbo].[sp_Update_DimCustomers]
AS
BEGIN

    SET NOCOUNT, XACT_ABORT ON;

    DECLARE @CompanyId bigint = 19;   -- empresa de Goal que carga este datamart
    DECLARE @Repeated  int;

    -- Identificador de la corrida: el trigger lo lee y lo graba en DimXProcessLOG
    DECLARE @RunId uniqueidentifier = NEWID();
    EXEC sys.sp_set_session_context N'RunId', @RunId;

    BEGIN TRY

        ----------------------------------------------------------------------------------------
        -- PASO 1: materializar el origen una sola vez, con la collation de esta base.
        --         La PK falla de forma ruidosa si Goal trae un cliente repetido.
        ----------------------------------------------------------------------------------------
        DROP TABLE IF EXISTS #GoalCustomers;
        CREATE TABLE #GoalCustomers (
            CustomerCodeX  varchar(30)  COLLATE DATABASE_DEFAULT NOT NULL PRIMARY KEY,
            CustomerCode   varchar(15)  COLLATE DATABASE_DEFAULT NOT NULL,
            CustomerName   varchar(150) COLLATE DATABASE_DEFAULT NULL,
            CustomerType   varchar(50)  COLLATE DATABASE_DEFAULT NULL,
            IdBusinessType smallint     NOT NULL,
            AddressCode    varchar(10)  COLLATE DATABASE_DEFAULT NOT NULL,
            AddressName    varchar(200) COLLATE DATABASE_DEFAULT NULL,
            IdIDType       smallint     NOT NULL,
            IDNumber       varchar(50)  COLLATE DATABASE_DEFAULT NULL,
            Latitude       float        NULL,
            Longitude      float        NULL,
            IdUbigeo       smallint     NOT NULL,
            Phone          varchar(50)  COLLATE DATABASE_DEFAULT NULL,
            Email          varchar(150) COLLATE DATABASE_DEFAULT NULL,
            CreateDate     datetime     NULL,
            UpdateDate     datetime     NULL,
            IsActive       char(1)      COLLATE DATABASE_DEFAULT NOT NULL
        );

        -- Direcciones de despacho activas; si se repite cliente y codigo, queda la de mayor id
        DROP TABLE IF EXISTS #Addr;
        SELECT
            a.business_partner_id                                          AS PartnerId,
            LEFT(TRIM(a.code), 10)                                         AS AddressCode,
            NULLIF(LEFT(TRIM(REPLACE(REPLACE(a.address, CHAR(13), ' '), CHAR(10), ' ')), 200), '') AS AddressName,
            NULLIF(LEFT(TRIM(a.phone), 50), '')                            AS Phone,
            NULLIF(TRIM(a.coordinates), '')                                AS Coordinates,
            NULLIF(TRIM(a.ubigeo_code), '')                                AS UbigeoCode,
            ROW_NUMBER() OVER (PARTITION BY a.business_partner_id, TRIM(a.code)
                               ORDER BY a.id DESC)                         AS rn
        INTO #Addr
        FROM DW_PRT.goal.business_partner_addresses a
        WHERE a.company_id = @CompanyId
          AND a.address_type = 'S'
          AND a.status = 'A'
          AND a.business_partner_id IS NOT NULL
          AND NULLIF(TRIM(a.code), '') IS NOT NULL;

        SELECT @Repeated = COUNT(*) FROM #Addr WHERE rn > 1;
        DELETE FROM #Addr WHERE rn > 1;

        -- Ubigeo de respaldo: el del ultimo pedido a cada direccion que trae distrito
        DROP TABLE IF EXISTS #OrderUbigeo;
        WITH o AS (
            SELECT
                x.CodeX            AS CustomerCodeX,
                TRIM(o.department) AS DepartamentName,
                TRIM(o.province)   AS ProvinceName,
                TRIM(o.district)   AS DistrictName,
                ROW_NUMBER() OVER (PARTITION BY x.CodeX ORDER BY o.order_date DESC, o.id DESC) AS rn
            FROM DW_PRT.goal.orders o
            CROSS APPLY (VALUES (TRIM(o.customer_code))) c (Code)
            CROSS APPLY (VALUES (CASE WHEN CHARINDEX('-', c.Code) > 0 THEN c.Code ELSE c.Code + '-001' END)) x (CodeX)
            WHERE o.company_id = @CompanyId
              AND o.status = 'A'
              AND o.deleted_at IS NULL
              AND NULLIF(TRIM(o.district), '') IS NOT NULL
              AND NULLIF(c.Code, '') IS NOT NULL
        )
        SELECT o.CustomerCodeX COLLATE DATABASE_DEFAULT AS CustomerCodeX, MIN(u.IdUbigeo) AS IdUbigeo
        INTO #OrderUbigeo
        FROM o
        INNER JOIN dbo.DimUbigeos u
            ON  u.DistrictName    COLLATE Latin1_General_CI_AI = o.DistrictName    COLLATE Latin1_General_CI_AI
            AND u.ProvinceName    COLLATE Latin1_General_CI_AI = o.ProvinceName    COLLATE Latin1_General_CI_AI
            AND u.DepartamentName COLLATE Latin1_General_CI_AI = o.DepartamentName COLLATE Latin1_General_CI_AI
            AND u.IdUbigeo <> 0
        WHERE o.rn = 1
        GROUP BY o.CustomerCodeX;

        INSERT INTO #GoalCustomers (
            CustomerCodeX, CustomerCode, CustomerName, CustomerType, IdBusinessType, AddressCode, AddressName,
            IdIDType, IDNumber, Latitude, Longitude, IdUbigeo, Phone, Email, CreateDate, UpdateDate, IsActive)
        SELECT
            x.CodeX,
            TRIM(b.customer_code),
            LEFT(TRIM(b.name), 150),
            CASE WHEN TRIM(b.customer_code) LIKE 'EM%' THEN 'Interno'
                 WHEN TRIM(b.customer_code) LIKE 'PM%' THEN 'Proveedor'
                 ELSE 'Externo' END,
            ISNULL(dt.IdBusinessType, 0),
            x.AddressCode,
            a.AddressName,
            CASE WHEN b.tax_id_type_id IN (1, 2, 3) THEN b.tax_id_type_id ELSE 0 END,
            NULLIF(LEFT(TRIM(b.tax_id), 50), ''),
            CASE WHEN g.Lat = 0 AND g.Lon = 0 THEN NULL ELSE g.Lat END,
            CASE WHEN g.Lat = 0 AND g.Lon = 0 THEN NULL ELSE g.Lon END,
            COALESCE(ua.IdUbigeo, ou.IdUbigeo, 0),
            a.Phone,
            NULLIF(LEFT(TRIM(b.email), 150), ''),
            b.created_at,
            b.updated_at,
            'A'
        FROM DW_PRT.goal.business_partners b
        LEFT JOIN #Addr a
            ON a.PartnerId = b.id
        CROSS APPLY (VALUES (ISNULL(a.AddressCode, '001'))) ac (AddressCode)
        CROSS APPLY (VALUES (TRIM(b.customer_code) + '-' + ac.AddressCode, ac.AddressCode)) x (CodeX, AddressCode)
        CROSS APPLY (VALUES (
            CASE WHEN ISJSON(a.Coordinates) = 1
                 THEN TRY_CONVERT(float, COALESCE(JSON_VALUE(a.Coordinates, '$[0]'), JSON_VALUE(a.Coordinates, '$.latitude'))) END,
            CASE WHEN ISJSON(a.Coordinates) = 1
                 THEN TRY_CONVERT(float, COALESCE(JSON_VALUE(a.Coordinates, '$[1]'), JSON_VALUE(a.Coordinates, '$.longitude'))) END
        )) g (Lat, Lon)
        LEFT JOIN DW_PRT.goal.business_types n
            ON n.id = b.business_type_id AND n.status = 'A'
        LEFT JOIN DW_PRT.goal.business_types p
            ON p.id = n.parent_id
        LEFT JOIN dbo.DimBusinessType dt
            ON  dt.BusinessTypeCode    = TRIM(ISNULL(p.code, n.code)) COLLATE DATABASE_DEFAULT
            AND dt.SubBusinessTypeCode = CASE WHEN p.id IS NULL THEN '-' ELSE TRIM(n.code) END COLLATE DATABASE_DEFAULT
        LEFT JOIN dbo.DimUbigeos ua
            ON ua.UbigeoCode = a.UbigeoCode COLLATE DATABASE_DEFAULT AND ua.IdUbigeo <> 0
        LEFT JOIN #OrderUbigeo ou
            ON ou.CustomerCodeX = x.CodeX COLLATE DATABASE_DEFAULT
        WHERE b.company_id = @CompanyId
          AND b.status = 'A'
          AND NULLIF(TRIM(b.customer_code), '') IS NOT NULL;

        -- Direccion sin ubigeo ni pedido con distrito: el de la direccion 001 del mismo cliente
        UPDATE g
        SET g.IdUbigeo = g1.IdUbigeo
        FROM #GoalCustomers g
        INNER JOIN #GoalCustomers g1
            ON g1.CustomerCode = g.CustomerCode AND g1.AddressCode = '001'
        WHERE g.IdUbigeo = 0
          AND g.AddressCode <> '001'
          AND g1.IdUbigeo <> 0;

        BEGIN TRANSACTION;

        ----------------------------------------------------------------------------------------
        -- PASO 2: fila 0 = sin dato
        ----------------------------------------------------------------------------------------
        IF NOT EXISTS (SELECT 1 FROM dbo.DimCustomers WHERE IdCustomer = 0)
        BEGIN
            SET IDENTITY_INSERT dbo.DimCustomers ON;
            INSERT INTO dbo.DimCustomers (
                IdCustomer, CustomerCode, CustomerName, CustomerCodeX, CustomerType, IdBusinessType, AddressCode,
                IdIDType, IdUbigeo, IsActive)
            VALUES (
                0, '-', 'SIN CLIENTE', '-', 'Externo', 0, '-', 0, 0, 'A');
            SET IDENTITY_INSERT dbo.DimCustomers OFF;
        END

        ----------------------------------------------------------------------------------------
        -- PASO 3: insertar los clientes y direcciones nuevos
        ----------------------------------------------------------------------------------------
        INSERT INTO dbo.DimCustomers (
            CustomerCode, CustomerName, CustomerCodeX, CustomerType, IdBusinessType, AddressCode, AddressName,
            IdIDType, IDNumber, Latitude, Longitude, IdUbigeo, Phone, Email, IsActive, CreateDate, UpdateDate)
        SELECT
            s.CustomerCode, s.CustomerName, s.CustomerCodeX, s.CustomerType, s.IdBusinessType, s.AddressCode,
            s.AddressName, s.IdIDType, s.IDNumber, s.Latitude, s.Longitude, s.IdUbigeo, s.Phone, s.Email,
            s.IsActive, s.CreateDate, s.UpdateDate
        FROM #GoalCustomers s
        WHERE NOT EXISTS (
            SELECT 1 FROM dbo.DimCustomers d
            WHERE d.CustomerCodeX = s.CustomerCodeX
        );

        ----------------------------------------------------------------------------------------
        -- PASO 4: actualizar solo las filas que cambiaron (INTERSECT trata NULL = NULL)
        ----------------------------------------------------------------------------------------
        UPDATE d
            SET d.CustomerName   = s.CustomerName,
                d.CustomerType   = s.CustomerType,
                d.IdBusinessType = s.IdBusinessType,
                d.AddressName    = s.AddressName,
                d.IdIDType       = s.IdIDType,
                d.IDNumber       = s.IDNumber,
                d.Latitude       = s.Latitude,
                d.Longitude      = s.Longitude,
                d.IdUbigeo       = s.IdUbigeo,
                d.Phone          = s.Phone,
                d.Email          = s.Email,
                d.IsActive       = s.IsActive,
                d.CreateDate     = s.CreateDate,
                d.UpdateDate     = s.UpdateDate
        FROM dbo.DimCustomers d
        INNER JOIN #GoalCustomers s ON s.CustomerCodeX = d.CustomerCodeX
        WHERE NOT EXISTS (
            SELECT d.CustomerName, d.CustomerType, d.IdBusinessType, d.AddressName, d.IdIDType, d.IDNumber,
                   d.Latitude, d.Longitude, d.IdUbigeo, d.Phone, d.Email, d.IsActive, d.CreateDate, d.UpdateDate
            INTERSECT
            SELECT s.CustomerName, s.CustomerType, s.IdBusinessType, s.AddressName, s.IdIDType, s.IDNumber,
                   s.Latitude, s.Longitude, s.IdUbigeo, s.Phone, s.Email, s.IsActive, s.CreateDate, s.UpdateDate
        );

        ----------------------------------------------------------------------------------------
        -- PASO 5: 'I' para lo que ya no viene activo de Goal (nunca se borra)
        ----------------------------------------------------------------------------------------
        UPDATE d
            SET d.IsActive = 'I'
        FROM dbo.DimCustomers d
        WHERE d.IdCustomer <> 0
          AND (d.IsActive IS NULL OR d.IsActive <> 'I')
          AND NOT EXISTS (SELECT 1 FROM #GoalCustomers s WHERE s.CustomerCodeX = d.CustomerCodeX);

        COMMIT TRANSACTION;

        EXEC sys.sp_set_session_context N'RunId', NULL;   -- limpia el RunId de la sesion

        IF @Repeated > 0
            RAISERROR('DimCustomers: %d direcciones repetidas en Goal (mismo cliente y codigo); se uso la de mayor id.',
                      10, 1, @Repeated) WITH NOWAIT;

    END TRY
    BEGIN CATCH

        IF XACT_STATE() <> 0
            ROLLBACK TRANSACTION;

        EXEC sys.sp_set_session_context N'RunId', NULL;   -- limpia el RunId de la sesion

        THROW;

    END CATCH;
END
GO
