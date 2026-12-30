/*==================================================================================================
  dbo.sp_Update_DimOrders
  Origen : DW_PRT.goal.orders, solo company_id = 19, status = 'A', sin deleted_at y con order_date
           dentro del periodo. Entran todos los tipos y estados: el hecho decide que pedidos usa.
  Llave  : OrderCode = order_number de Goal (200000537), unico en la empresa. El codigo largo de Goal
           (order_code: 111019-2612-200000537-8) no se guarda; se busca en goal.orders por el numero.
  Fila 0 : 'SIN PEDIDO'
  Reglas : un pedido del periodo que deja de venir activo queda con 'I' (nunca se borra).
           Anulacion: codigo (NO_STOCK, MASS_CANCEL...), motivo (el texto de Goal) y fecha
           (cancelled_at). Quedan en NULL si el pedido no esta anulado o Goal no los trae.
           Si Goal repite un numero, se detiene sin tocar nada: dos pedidos distintos caerian en la
           misma fila.
           Sin trigger de log: el estado de los pedidos cambia todos los dias.
  Uso    : lo llaman sp_Update_Fact_Orders y sp_Update_Fact_Sales con su periodo.
  Fechas : CreateDate y UpdateDate son created_at y updated_at de Goal
==================================================================================================*/
CREATE PROCEDURE [dbo].[sp_Update_DimOrders]
    @Period char(6) = NULL   -- NULL = mes actual (yyyyMM)
AS
BEGIN

    SET NOCOUNT, XACT_ABORT ON;

    DECLARE @CompanyId bigint = 19;   -- empresa de Goal que carga este datamart

    IF @Period IS NULL
        SET @Period = CONVERT(char(6), GETDATE(), 112);

    DECLARE @Ini date = CONVERT(date, @Period + '01', 112);
    DECLARE @Fin date = DATEADD(MONTH, 1, @Ini);

    BEGIN TRY

        ----------------------------------------------------------------------------------------
        -- PASO 1: materializar el origen una sola vez, con la collation de esta base.
        --         El numero tiene que ser unico en toda la empresa y no solo en el periodo: si Goal
        --         reiniciara la numeracion, un pedido nuevo pisaria la fila de uno anterior.
        ----------------------------------------------------------------------------------------
        IF EXISTS (
            SELECT 1
            FROM DW_PRT.goal.orders o
            WHERE o.company_id = @CompanyId
              AND o.status = 'A'
              AND o.deleted_at IS NULL
              AND o.order_number IS NOT NULL
            GROUP BY o.order_number
            HAVING COUNT(*) > 1)
            THROW 50004, 'goal.orders trae un numero de pedido repetido (order_number). DimOrders no se modifico.', 1;

        DROP TABLE IF EXISTS #GoalOrders;
        CREATE TABLE #GoalOrders (
            OrderCode              varchar(50)  COLLATE DATABASE_DEFAULT NOT NULL PRIMARY KEY,
            OrderType              varchar(20)  COLLATE DATABASE_DEFAULT NULL,
            OrderStatus            varchar(30)  COLLATE DATABASE_DEFAULT NULL,
            OrderSource            varchar(20)  COLLATE DATABASE_DEFAULT NULL,
            OrderDate              date         NULL,
            DeliveryDate           date         NULL,
            CancellationReasonCode varchar(50)  COLLATE DATABASE_DEFAULT NULL,
            CancellationReason     varchar(250) COLLATE DATABASE_DEFAULT NULL,
            CancelledDate          date         NULL,
            CreateDate             datetime     NULL,
            UpdateDate             datetime     NULL,
            IsActive               char(1)      COLLATE DATABASE_DEFAULT NOT NULL
        );

        INSERT INTO #GoalOrders (
            OrderCode, OrderType, OrderStatus, OrderSource, OrderDate, DeliveryDate,
            CancellationReasonCode, CancellationReason, CancelledDate, CreateDate, UpdateDate, IsActive)
        SELECT
            CONVERT(varchar(50), o.order_number),
            NULLIF(LEFT(TRIM(o.order_type), 20), ''),
            NULLIF(LEFT(TRIM(o.order_status), 30), ''),
            NULLIF(LEFT(TRIM(o.order_source), 20), ''),
            o.order_date,
            o.delivery_date,
            NULLIF(LEFT(TRIM(o.cancellation_reason_code), 50), ''),
            NULLIF(LEFT(TRIM(REPLACE(REPLACE(o.cancellation_reason, CHAR(13), ' '), CHAR(10), ' ')), 250), ''),
            o.cancelled_at,
            o.created_at,
            o.updated_at,
            'A'
        FROM DW_PRT.goal.orders o
        WHERE o.company_id = @CompanyId
          AND o.status = 'A'
          AND o.deleted_at IS NULL
          AND o.order_date >= @Ini
          AND o.order_date <  @Fin
          AND o.order_number IS NOT NULL;

        BEGIN TRANSACTION;

        ----------------------------------------------------------------------------------------
        -- PASO 2: fila 0 = sin dato
        ----------------------------------------------------------------------------------------
        IF NOT EXISTS (SELECT 1 FROM dbo.DimOrders WHERE IdOrder = 0)
        BEGIN
            SET IDENTITY_INSERT dbo.DimOrders ON;
            INSERT INTO dbo.DimOrders (IdOrder, OrderCode, IsActive)
            VALUES (0, 'SIN PEDIDO', 'A');
            SET IDENTITY_INSERT dbo.DimOrders OFF;
        END

        ----------------------------------------------------------------------------------------
        -- PASO 3: insertar los pedidos nuevos
        ----------------------------------------------------------------------------------------
        INSERT INTO dbo.DimOrders (
            OrderCode, OrderType, OrderStatus, OrderSource, OrderDate, DeliveryDate,
            CancellationReasonCode, CancellationReason, CancelledDate, CreateDate, UpdateDate, IsActive)
        SELECT
            s.OrderCode, s.OrderType, s.OrderStatus, s.OrderSource, s.OrderDate, s.DeliveryDate,
            s.CancellationReasonCode, s.CancellationReason, s.CancelledDate, s.CreateDate, s.UpdateDate, s.IsActive
        FROM #GoalOrders s
        WHERE NOT EXISTS (
            SELECT 1 FROM dbo.DimOrders d
            WHERE d.OrderCode = s.OrderCode
        );

        ----------------------------------------------------------------------------------------
        -- PASO 4: actualizar solo las filas que cambiaron (INTERSECT trata NULL = NULL)
        ----------------------------------------------------------------------------------------
        UPDATE d
            SET d.OrderType              = s.OrderType,
                d.OrderStatus            = s.OrderStatus,
                d.OrderSource            = s.OrderSource,
                d.OrderDate              = s.OrderDate,
                d.DeliveryDate           = s.DeliveryDate,
                d.CancellationReasonCode = s.CancellationReasonCode,
                d.CancellationReason     = s.CancellationReason,
                d.CancelledDate          = s.CancelledDate,
                d.CreateDate             = s.CreateDate,
                d.UpdateDate             = s.UpdateDate,
                d.IsActive               = s.IsActive
        FROM dbo.DimOrders d
        INNER JOIN #GoalOrders s ON s.OrderCode = d.OrderCode
        WHERE NOT EXISTS (
            SELECT d.OrderType, d.OrderStatus, d.OrderSource, d.OrderDate, d.DeliveryDate,
                   d.CancellationReasonCode, d.CancellationReason, d.CancelledDate, d.CreateDate, d.UpdateDate, d.IsActive
            INTERSECT
            SELECT s.OrderType, s.OrderStatus, s.OrderSource, s.OrderDate, s.DeliveryDate,
                   s.CancellationReasonCode, s.CancellationReason, s.CancelledDate, s.CreateDate, s.UpdateDate, s.IsActive
        );

        ----------------------------------------------------------------------------------------
        -- PASO 5: 'I' para los pedidos del periodo que ya no vienen activos de Goal
        ----------------------------------------------------------------------------------------
        UPDATE d
            SET d.IsActive = 'I'
        FROM dbo.DimOrders d
        WHERE d.IdOrder <> 0
          AND d.OrderDate >= @Ini
          AND d.OrderDate <  @Fin
          AND (d.IsActive IS NULL OR d.IsActive <> 'I')
          AND NOT EXISTS (SELECT 1 FROM #GoalOrders s WHERE s.OrderCode = d.OrderCode);

        COMMIT TRANSACTION;

    END TRY
    BEGIN CATCH

        IF XACT_STATE() <> 0
            ROLLBACK TRANSACTION;

        THROW;

    END CATCH;
END
GO
