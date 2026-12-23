/*==================================================================================================
  dbo.sp_Update_DimClassifications
  Origen : DW_PRT.goal.product_clasifications (arbol por parent_id, 4 niveles)
  Destino: una fila por linea (nivel 4) asignada a productos (en ambos casos solo company_id = 19
           y status = 'A'), con sus niveles en columnas:
               nivel 1 = clase      (ClassCode / ClassName)
               nivel 2 = familia    (FamilyCode / FamilyName)
               nivel 3 = subfamilia (SubfamilyCode / SubfamilyName)
               nivel 4 = linea      (LineCode / LineName), la clasificacion del producto y la llave
  Reglas : solo se cargan las clasificaciones de nivel 4. Si un producto tiene una clasificacion de
           otro nivel, no cruza en sp_Update_DimProducts (queda en 0) y este SP avisa cuantas hay.
           Un ancestro sin codigo o sin nombre queda como '-' / 'SIN <NIVEL>'.
  Fila 0 : '-' en los 4 codigos; 'SIN CLASE', 'SIN FAMILIA', 'SIN SUBFAMILIA', 'SIN LINEA'
  Fechas : CreateDate y UpdateDate son created_at y updated_at de Goal (los de la linea)
  Nota   : el nivel se cuenta desde la raiz siguiendo parent_id, no se lee de la columna level.
           Un ancestro inactivo se conserva solo para dar nombre a su nivel: si se quitara, sus
           hijos subirian de nivel (una subfamilia pasaria a ser familia).
==================================================================================================*/
CREATE PROCEDURE [dbo].[sp_Update_DimClassifications]
AS
BEGIN

    SET NOCOUNT, XACT_ABORT ON;

    DECLARE @CompanyId bigint = 19;   -- empresa de Goal que carga este datamart

    -- Identificador de la corrida: el trigger lo lee y lo graba en DimXProcessLOG
    DECLARE @RunId uniqueidentifier = NEWID();
    EXEC sys.sp_set_session_context N'RunId', @RunId;

    BEGIN TRY

        ----------------------------------------------------------------------------------------
        -- PASO 1: materializar el arbol de Goal una sola vez, con la collation de esta base
        ----------------------------------------------------------------------------------------
        DROP TABLE IF EXISTS #Nodes;
        CREATE TABLE #Nodes (
            Id         bigint       NOT NULL PRIMARY KEY,
            ParentId   bigint       NULL,
            Code       varchar(50)  COLLATE DATABASE_DEFAULT NULL,
            Name       varchar(100) COLLATE DATABASE_DEFAULT NULL,
            CreateDate datetime     NULL,
            UpdateDate datetime     NULL,
            IsActive   char(1)      COLLATE DATABASE_DEFAULT NOT NULL
        );

        INSERT INTO #Nodes (Id, ParentId, Code, Name, CreateDate, UpdateDate, IsActive)
        SELECT c.id, c.parent_id, NULLIF(TRIM(c.code), ''), NULLIF(LEFT(TRIM(c.name), 100), ''),
               c.created_at, c.updated_at,
               CASE WHEN c.company_id = @CompanyId AND c.status = 'A' THEN 'A' ELSE 'I' END
        FROM DW_PRT.goal.product_clasifications c
        WHERE c.id IS NOT NULL;

        ----------------------------------------------------------------------------------------
        -- PASO 2: aplanar. n = linea del producto (nivel 4); p1 = subfamilia, p2 = familia,
        --         p3 = clase. Si hay un quinto nivel (o un ciclo en parent_id) se detiene con
        --         error, en vez de cargar una jerarquia incompleta.
        ----------------------------------------------------------------------------------------
        IF EXISTS (
            SELECT 1
            FROM #Nodes n
            INNER JOIN #Nodes p1 ON p1.Id = n.ParentId
            INNER JOIN #Nodes p2 ON p2.Id = p1.ParentId
            INNER JOIN #Nodes p3 ON p3.Id = p2.ParentId
            INNER JOIN #Nodes p4 ON p4.Id = p3.ParentId
            WHERE n.IsActive = 'A'
              AND EXISTS (SELECT 1 FROM DW_PRT.goal.products p
                          WHERE p.product_clasification_id = n.Id AND p.company_id = @CompanyId AND p.status = 'A')
        )
            THROW 50001, 'goal.product_clasifications tiene productos con mas de 4 niveles de clasificacion (o un ciclo en parent_id).', 1;

        -- Clasificaciones con productos que no son de nivel 4: sus productos quedan en 0
        DECLARE @NotLine int = (
            SELECT COUNT(*)
            FROM #Nodes n
            LEFT JOIN #Nodes p1 ON p1.Id = n.ParentId
            LEFT JOIN #Nodes p2 ON p2.Id = p1.ParentId
            LEFT JOIN #Nodes p3 ON p3.Id = p2.ParentId
            WHERE n.IsActive = 'A'
              AND p3.Id IS NULL
              AND EXISTS (SELECT 1 FROM DW_PRT.goal.products p
                          WHERE p.product_clasification_id = n.Id AND p.company_id = @CompanyId AND p.status = 'A')
        );
        IF @NotLine > 0
            RAISERROR('sp_Update_DimClassifications: %d clasificaciones con productos no son de nivel 4 (linea); sus productos quedan en 0 ''SIN CLASE''.', 10, 1, @NotLine) WITH NOWAIT;

        DROP TABLE IF EXISTS #GoalClassifications;
        CREATE TABLE #GoalClassifications (
            LineCode      varchar(50)  COLLATE DATABASE_DEFAULT NOT NULL PRIMARY KEY,
            ClassCode     varchar(50)  COLLATE DATABASE_DEFAULT NOT NULL,
            ClassName     varchar(100) COLLATE DATABASE_DEFAULT NOT NULL,
            FamilyCode    varchar(50)  COLLATE DATABASE_DEFAULT NOT NULL,
            FamilyName    varchar(100) COLLATE DATABASE_DEFAULT NOT NULL,
            SubfamilyCode varchar(50)  COLLATE DATABASE_DEFAULT NOT NULL,
            SubfamilyName varchar(100) COLLATE DATABASE_DEFAULT NOT NULL,
            LineName      varchar(100) COLLATE DATABASE_DEFAULT NULL,
            CreateDate    datetime     NULL,
            UpdateDate    datetime     NULL,
            IsActive      char(1)      COLLATE DATABASE_DEFAULT NOT NULL
        );

        INSERT INTO #GoalClassifications (
            LineCode, ClassCode, ClassName, FamilyCode, FamilyName,
            SubfamilyCode, SubfamilyName, LineName, CreateDate, UpdateDate, IsActive)
        SELECT
            n.Code,
            ISNULL(p3.Code, '-'),
            ISNULL(p3.Name, 'SIN CLASE'),
            ISNULL(p2.Code, '-'),
            ISNULL(p2.Name, 'SIN FAMILIA'),
            ISNULL(p1.Code, '-'),
            ISNULL(p1.Name, 'SIN SUBFAMILIA'),
            n.Name,
            n.CreateDate,
            n.UpdateDate,
            n.IsActive
        FROM #Nodes n
        INNER JOIN #Nodes p1 ON p1.Id = n.ParentId    -- solo nivel 4: con los 3 ancestros
        INNER JOIN #Nodes p2 ON p2.Id = p1.ParentId
        INNER JOIN #Nodes p3 ON p3.Id = p2.ParentId
        WHERE n.IsActive = 'A'
          AND n.Code IS NOT NULL
          AND EXISTS (SELECT 1 FROM DW_PRT.goal.products p
                      WHERE p.product_clasification_id = n.Id AND p.company_id = @CompanyId AND p.status = 'A');

        BEGIN TRANSACTION;

        ----------------------------------------------------------------------------------------
        -- PASO 3: fila 0 = sin dato
        ----------------------------------------------------------------------------------------
        IF NOT EXISTS (SELECT 1 FROM dbo.DimClassifications WHERE IdClassification = 0)
        BEGIN
            SET IDENTITY_INSERT dbo.DimClassifications ON;
            INSERT INTO dbo.DimClassifications (
                IdClassification, ClassCode, ClassName, FamilyCode, FamilyName,
                SubfamilyCode, SubfamilyName, LineCode, LineName, IsActive)
            VALUES (
                0, '-', 'SIN CLASE', '-', 'SIN FAMILIA',
                '-', 'SIN SUBFAMILIA', '-', 'SIN LINEA', 'A');
            SET IDENTITY_INSERT dbo.DimClassifications OFF;
        END

        ----------------------------------------------------------------------------------------
        -- PASO 4: insertar lineas nuevas
        ----------------------------------------------------------------------------------------
        INSERT INTO dbo.DimClassifications (
            ClassCode, ClassName, FamilyCode, FamilyName,
            SubfamilyCode, SubfamilyName, LineCode, LineName, CreateDate, UpdateDate, IsActive)
        SELECT
            s.ClassCode, s.ClassName, s.FamilyCode, s.FamilyName,
            s.SubfamilyCode, s.SubfamilyName, s.LineCode, s.LineName, s.CreateDate, s.UpdateDate, s.IsActive
        FROM #GoalClassifications s
        WHERE NOT EXISTS (
            SELECT 1 FROM dbo.DimClassifications d
            WHERE d.LineCode = s.LineCode
        );

        ----------------------------------------------------------------------------------------
        -- PASO 5: actualizar solo las filas que cambiaron (INTERSECT trata NULL = NULL)
        ----------------------------------------------------------------------------------------
        UPDATE d
            SET d.ClassCode     = s.ClassCode,
                d.ClassName     = s.ClassName,
                d.FamilyCode    = s.FamilyCode,
                d.FamilyName    = s.FamilyName,
                d.SubfamilyCode = s.SubfamilyCode,
                d.SubfamilyName = s.SubfamilyName,
                d.LineName      = s.LineName,
                d.CreateDate    = s.CreateDate,
                d.UpdateDate    = s.UpdateDate,
                d.IsActive      = s.IsActive
        FROM dbo.DimClassifications d
        INNER JOIN #GoalClassifications s ON s.LineCode = d.LineCode
        WHERE NOT EXISTS (
            SELECT d.ClassCode, d.ClassName, d.FamilyCode, d.FamilyName,
                   d.SubfamilyCode, d.SubfamilyName, d.LineName, d.CreateDate, d.UpdateDate, d.IsActive
            INTERSECT
            SELECT s.ClassCode, s.ClassName, s.FamilyCode, s.FamilyName,
                   s.SubfamilyCode, s.SubfamilyName, s.LineName, s.CreateDate, s.UpdateDate, s.IsActive
        );

        ----------------------------------------------------------------------------------------
        -- PASO 6: 'I' para las que ya no vienen activas de Goal (nunca se borran)
        ----------------------------------------------------------------------------------------
        UPDATE d
            SET d.IsActive = 'I'
        FROM dbo.DimClassifications d
        WHERE d.IdClassification <> 0
          AND (d.IsActive IS NULL OR d.IsActive <> 'I')
          AND NOT EXISTS (SELECT 1 FROM #GoalClassifications s WHERE s.LineCode = d.LineCode);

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
