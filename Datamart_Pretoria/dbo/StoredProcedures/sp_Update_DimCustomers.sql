/*==================================================================================================
  dbo.sp_Update_DimCustomers
  Origen  : DW_PRT.goal.business_partners, solo company_id = 19 y status = 'A'
  Requiere: DimBusinessType ya cargada y DimIDTypes (tabla fija)
  Fila 0  : 'SIN CLIENTE'
  Tipo    : CustomerType = 'Interno' si el codigo empieza con EM (empleados); 'Externo' en los demas
  Doc.    : tax_id_type_id 1 = DNI, 2 = CE, 3 = RUC, igual que DimIDTypes; otro valor -> 0
  Sin origen en Goal todavia: direccion, ubigeo, latitud, longitud, telefono y linea de credito.
            El canal y la sede salen de la cartera, no del cliente.
  Fechas  : CreateDate y UpdateDate son created_at y updated_at de Goal
==================================================================================================*/
CREATE PROCEDURE [dbo].[sp_Update_DimCustomers]
AS
BEGIN

    SET NOCOUNT, XACT_ABORT ON;

    DECLARE @CompanyId bigint = 19;   -- empresa de Goal que carga este datamart

    -- Identificador de la corrida: el trigger lo lee y lo graba en DimXProcessLOG
    DECLARE @RunId uniqueidentifier = NEWID();
    EXEC sys.sp_set_session_context N'RunId', @RunId;

    BEGIN TRY

        ----------------------------------------------------------------------------------------
        -- PASO 1: materializar el origen una sola vez, con la collation de esta base.
        --         La PK falla de forma ruidosa si Goal trae un codigo repetido.
        ----------------------------------------------------------------------------------------
        DROP TABLE IF EXISTS #GoalCustomers;
        CREATE TABLE #GoalCustomers (
            CustomerCode   varchar(15)  COLLATE DATABASE_DEFAULT NOT NULL PRIMARY KEY,
            CustomerName   varchar(150) COLLATE DATABASE_DEFAULT NULL,
            CustomerType   varchar(50)  COLLATE DATABASE_DEFAULT NULL,
            IdBusinessType smallint     NOT NULL,
            IdIDType       smallint     NOT NULL,
            IDNumber       varchar(50)  COLLATE DATABASE_DEFAULT NULL,
            Email          varchar(150) COLLATE DATABASE_DEFAULT NULL,
            CreateDate     datetime     NULL,
            UpdateDate     datetime     NULL,
            IsActive       char(1)      COLLATE DATABASE_DEFAULT NOT NULL
        );

        INSERT INTO #GoalCustomers (
            CustomerCode, CustomerName, CustomerType, IdBusinessType, IdIDType, IDNumber, Email,
            CreateDate, UpdateDate, IsActive)
        SELECT
            TRIM(b.customer_code),
            LEFT(TRIM(b.name), 150),
            CASE WHEN TRIM(b.customer_code) LIKE 'EM%' THEN 'Interno' ELSE 'Externo' END,
            ISNULL(dt.IdBusinessType, 0),
            CASE WHEN b.tax_id_type_id IN (1, 2, 3) THEN b.tax_id_type_id ELSE 0 END,
            NULLIF(LEFT(TRIM(b.tax_id), 50), ''),
            NULLIF(LEFT(TRIM(b.email), 150), ''),
            b.created_at,
            b.updated_at,
            'A'
        FROM DW_PRT.goal.business_partners b
        LEFT JOIN DW_PRT.goal.business_types n
            ON n.id = b.business_type_id AND n.status = 'A'
        LEFT JOIN DW_PRT.goal.business_types p
            ON p.id = n.parent_id
        LEFT JOIN dbo.DimBusinessType dt
            ON  dt.BusinessTypeCode    = TRIM(ISNULL(p.code, n.code)) COLLATE DATABASE_DEFAULT
            AND dt.SubBusinessTypeCode = CASE WHEN p.id IS NULL THEN '-' ELSE TRIM(n.code) END COLLATE DATABASE_DEFAULT
        WHERE b.company_id = @CompanyId
          AND b.status = 'A'
          AND NULLIF(TRIM(b.customer_code), '') IS NOT NULL;

        BEGIN TRANSACTION;

        ----------------------------------------------------------------------------------------
        -- PASO 2: fila 0 = sin dato
        ----------------------------------------------------------------------------------------
        IF NOT EXISTS (SELECT 1 FROM dbo.DimCustomers WHERE IdCustomer = 0)
        BEGIN
            SET IDENTITY_INSERT dbo.DimCustomers ON;
            INSERT INTO dbo.DimCustomers (
                IdCustomer, CustomerCode, CustomerName, CustomerType, IdBusinessType, IdIDType, IsActive)
            VALUES (
                0, '-', 'SIN CLIENTE', 'Externo', 0, 0, 'A');
            SET IDENTITY_INSERT dbo.DimCustomers OFF;
        END

        ----------------------------------------------------------------------------------------
        -- PASO 3: insertar los clientes nuevos
        ----------------------------------------------------------------------------------------
        INSERT INTO dbo.DimCustomers (
            CustomerCode, CustomerName, CustomerType, IdBusinessType, IdIDType, IDNumber, Email,
            CreateDate, UpdateDate, IsActive)
        SELECT
            s.CustomerCode, s.CustomerName, s.CustomerType, s.IdBusinessType, s.IdIDType, s.IDNumber,
            s.Email, s.CreateDate, s.UpdateDate, s.IsActive
        FROM #GoalCustomers s
        WHERE NOT EXISTS (
            SELECT 1 FROM dbo.DimCustomers d
            WHERE d.CustomerCode = s.CustomerCode
        );

        ----------------------------------------------------------------------------------------
        -- PASO 4: actualizar solo las filas que cambiaron (INTERSECT trata NULL = NULL)
        ----------------------------------------------------------------------------------------
        UPDATE d
            SET d.CustomerName   = s.CustomerName,
                d.CustomerType   = s.CustomerType,
                d.IdBusinessType = s.IdBusinessType,
                d.IdIDType       = s.IdIDType,
                d.IDNumber       = s.IDNumber,
                d.Email          = s.Email,
                d.CreateDate     = s.CreateDate,
                d.UpdateDate     = s.UpdateDate,
                d.IsActive       = s.IsActive
        FROM dbo.DimCustomers d
        INNER JOIN #GoalCustomers s ON s.CustomerCode = d.CustomerCode
        WHERE NOT EXISTS (
            SELECT d.CustomerName, d.CustomerType, d.IdBusinessType, d.IdIDType, d.IDNumber, d.Email,
                   d.CreateDate, d.UpdateDate, d.IsActive
            INTERSECT
            SELECT s.CustomerName, s.CustomerType, s.IdBusinessType, s.IdIDType, s.IDNumber, s.Email,
                   s.CreateDate, s.UpdateDate, s.IsActive
        );

        ----------------------------------------------------------------------------------------
        -- PASO 5: 'I' para lo que ya no viene activo de Goal (nunca se borra)
        ----------------------------------------------------------------------------------------
        UPDATE d
            SET d.IsActive = 'I'
        FROM dbo.DimCustomers d
        WHERE d.IdCustomer <> 0
          AND (d.IsActive IS NULL OR d.IsActive <> 'I')
          AND NOT EXISTS (SELECT 1 FROM #GoalCustomers s WHERE s.CustomerCode = d.CustomerCode);

        COMMIT TRANSACTION;

        EXEC sys.sp_set_session_context N'RunId', NULL;   -- limpia el RunId de la sesion

    END TRY
    BEGIN CATCH

        IF XACT_STATE() <> 0
            ROLLBACK TRANSACTION;

        EXEC sys.sp_set_session_context N'RunId', NULL;   -- limpia el RunId de la sesion

        THROW;

    END CATCH;
END
GO
