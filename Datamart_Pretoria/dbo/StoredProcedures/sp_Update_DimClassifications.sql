/*==================================================================================================
  dbo.sp_Update_DimClassifications
  Origen : DW_PRT.goal.product_clasifications (arbol por parent_id, hasta 4 niveles)
  Destino: una fila por clasificacion asignada a productos (en ambos casos solo company_id = 19
           y status = 'A'), con sus niveles en columnas:
               nivel 1 = Line, nivel 2 = Category, nivel 3 = Family, nivel 4 = Content
           Un nivel que la clasificacion no alcanza queda como 'SIN <NIVEL>'.
  Fila 0 : 'SIN CLASIFICACION'
  Fechas : CreateDate y UpdateDate son created_at y updated_at de Goal
  Nota   : el nivel se cuenta desde la raiz siguiendo parent_id, no se lee de la columna level.
           Un ancestro inactivo se conserva solo para dar nombre a su nivel: si se quitara, sus
           hijos subirian de nivel (una Family pasaria a ser Line).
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
        -- PASO 2: aplanar. n = clasificacion del producto; p1, p2, p3 = sus ancestros.
        --         Si hay un quinto nivel (o un ciclo en parent_id) se detiene con error,
        --         en vez de cargar una jerarquia incompleta.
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

        DROP TABLE IF EXISTS #GoalClassifications;
        CREATE TABLE #GoalClassifications (
            ClassificationCode  varchar(50)  COLLATE DATABASE_DEFAULT NOT NULL PRIMARY KEY,
            ClassificationName  varchar(100) COLLATE DATABASE_DEFAULT NULL,
            ClassificationLevel tinyint      NOT NULL,
            Code_Line           varchar(50)  COLLATE DATABASE_DEFAULT NOT NULL,
            Name_Line           varchar(100) COLLATE DATABASE_DEFAULT NOT NULL,
            Code_Category       varchar(50)  COLLATE DATABASE_DEFAULT NOT NULL,
            Name_Category       varchar(100) COLLATE DATABASE_DEFAULT NOT NULL,
            Code_Family         varchar(50)  COLLATE DATABASE_DEFAULT NOT NULL,
            Name_Family         varchar(100) COLLATE DATABASE_DEFAULT NOT NULL,
            Code_Content        varchar(50)  COLLATE DATABASE_DEFAULT NOT NULL,
            Name_Content        varchar(100) COLLATE DATABASE_DEFAULT NOT NULL,
            CreateDate          datetime     NULL,
            UpdateDate          datetime     NULL,
            IsActive            char(1)      COLLATE DATABASE_DEFAULT NOT NULL
        );

        INSERT INTO #GoalClassifications (
            ClassificationCode, ClassificationName, ClassificationLevel,
            Code_Line, Name_Line, Code_Category, Name_Category,
            Code_Family, Name_Family, Code_Content, Name_Content, CreateDate, UpdateDate, IsActive)
        SELECT
            n.Code,
            n.Name,
            v.Level,
            ISNULL(CASE v.Level WHEN 1 THEN n.Code WHEN 2 THEN p1.Code WHEN 3 THEN p2.Code WHEN 4 THEN p3.Code END, 'SIN LINEA'),
            ISNULL(CASE v.Level WHEN 1 THEN n.Name WHEN 2 THEN p1.Name WHEN 3 THEN p2.Name WHEN 4 THEN p3.Name END, 'SIN LINEA'),
            ISNULL(CASE v.Level WHEN 2 THEN n.Code WHEN 3 THEN p1.Code WHEN 4 THEN p2.Code END, 'SIN CATEGORIA'),
            ISNULL(CASE v.Level WHEN 2 THEN n.Name WHEN 3 THEN p1.Name WHEN 4 THEN p2.Name END, 'SIN CATEGORIA'),
            ISNULL(CASE v.Level WHEN 3 THEN n.Code WHEN 4 THEN p1.Code END, 'SIN FAMILIA'),
            ISNULL(CASE v.Level WHEN 3 THEN n.Name WHEN 4 THEN p1.Name END, 'SIN FAMILIA'),
            ISNULL(CASE v.Level WHEN 4 THEN n.Code END, 'SIN CONTENIDO'),
            ISNULL(CASE v.Level WHEN 4 THEN n.Name END, 'SIN CONTENIDO'),
            n.CreateDate,
            n.UpdateDate,
            n.IsActive
        FROM #Nodes n
        LEFT JOIN #Nodes p1 ON p1.Id = n.ParentId
        LEFT JOIN #Nodes p2 ON p2.Id = p1.ParentId
        LEFT JOIN #Nodes p3 ON p3.Id = p2.ParentId
        CROSS APPLY (VALUES (
            CASE WHEN p3.Id IS NOT NULL THEN 4
                 WHEN p2.Id IS NOT NULL THEN 3
                 WHEN p1.Id IS NOT NULL THEN 2
                 ELSE 1 END
        )) v (Level)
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
                IdClassification, ClassificationCode, ClassificationName, ClassificationLevel,
                Code_Line, Name_Line, Code_Category, Name_Category,
                Code_Family, Name_Family, Code_Content, Name_Content, IsActive)
            VALUES (
                0, '-', 'SIN CLASIFICACION', 0,
                'SIN LINEA', 'SIN LINEA', 'SIN CATEGORIA', 'SIN CATEGORIA',
                'SIN FAMILIA', 'SIN FAMILIA', 'SIN CONTENIDO', 'SIN CONTENIDO', 'A');
            SET IDENTITY_INSERT dbo.DimClassifications OFF;
        END

        ----------------------------------------------------------------------------------------
        -- PASO 4: insertar clasificaciones nuevas
        ----------------------------------------------------------------------------------------
        INSERT INTO dbo.DimClassifications (
            ClassificationCode, ClassificationName, ClassificationLevel,
            Code_Line, Name_Line, Code_Category, Name_Category,
            Code_Family, Name_Family, Code_Content, Name_Content, CreateDate, UpdateDate, IsActive)
        SELECT
            s.ClassificationCode, s.ClassificationName, s.ClassificationLevel,
            s.Code_Line, s.Name_Line, s.Code_Category, s.Name_Category,
            s.Code_Family, s.Name_Family, s.Code_Content, s.Name_Content, s.CreateDate, s.UpdateDate, s.IsActive
        FROM #GoalClassifications s
        WHERE NOT EXISTS (
            SELECT 1 FROM dbo.DimClassifications d
            WHERE d.ClassificationCode = s.ClassificationCode
        );

        ----------------------------------------------------------------------------------------
        -- PASO 5: actualizar solo las filas que cambiaron (INTERSECT trata NULL = NULL)
        ----------------------------------------------------------------------------------------
        UPDATE d
            SET d.ClassificationName  = s.ClassificationName,
                d.ClassificationLevel = s.ClassificationLevel,
                d.Code_Line           = s.Code_Line,
                d.Name_Line           = s.Name_Line,
                d.Code_Category       = s.Code_Category,
                d.Name_Category       = s.Name_Category,
                d.Code_Family         = s.Code_Family,
                d.Name_Family         = s.Name_Family,
                d.Code_Content        = s.Code_Content,
                d.Name_Content        = s.Name_Content,
                d.CreateDate          = s.CreateDate,
                d.UpdateDate          = s.UpdateDate,
                d.IsActive            = s.IsActive
        FROM dbo.DimClassifications d
        INNER JOIN #GoalClassifications s ON s.ClassificationCode = d.ClassificationCode
        WHERE NOT EXISTS (
            SELECT d.ClassificationName, d.ClassificationLevel, d.Code_Line, d.Name_Line,
                   d.Code_Category, d.Name_Category, d.Code_Family, d.Name_Family,
                   d.Code_Content, d.Name_Content, d.CreateDate, d.UpdateDate, d.IsActive
            INTERSECT
            SELECT s.ClassificationName, s.ClassificationLevel, s.Code_Line, s.Name_Line,
                   s.Code_Category, s.Name_Category, s.Code_Family, s.Name_Family,
                   s.Code_Content, s.Name_Content, s.CreateDate, s.UpdateDate, s.IsActive
        );

        ----------------------------------------------------------------------------------------
        -- PASO 6: 'I' para las que ya no vienen activas de Goal (nunca se borran)
        ----------------------------------------------------------------------------------------
        UPDATE d
            SET d.IsActive = 'I'
        FROM dbo.DimClassifications d
        WHERE d.IdClassification <> 0
          AND (d.IsActive IS NULL OR d.IsActive <> 'I')
          AND NOT EXISTS (SELECT 1 FROM #GoalClassifications s WHERE s.ClassificationCode = d.ClassificationCode);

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
