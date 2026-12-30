/*==================================================================================================
  cube.DimOrders: vista del cubo tabular de Pretoria
  Muestra: Los pedidos. OrderCode es el numero de pedido de Goal.
  Lee de : dbo.DimOrders
  Llave  : IdOrder
  Reglas : conserva la fila 0 ('SIN ...'), porque los hechos apuntan a ella. Sin fechas de carga.
           El anulado que no trae codigo o motivo en Goal sale 'SIN CODIGO' / 'SIN MOTIVO'; en un
           pedido que no esta anulado, los dos quedan en blanco.
==================================================================================================*/
CREATE VIEW [cube].[DimOrders]
AS
SELECT
    o.IdOrder,
    o.OrderCode,
    o.OrderType,
    o.OrderStatus,
    o.OrderSource,
    o.OrderDate,
    o.DeliveryDate,
    IIF(o.OrderStatus = 'CANCELLED', ISNULL(o.CancellationReasonCode, 'SIN CODIGO'), NULL) AS CancellationReasonCode,
    IIF(o.OrderStatus = 'CANCELLED', ISNULL(o.CancellationReason, 'SIN MOTIVO'), NULL) AS CancellationReason,
    o.CancelledDate,
    o.IsActive
FROM dbo.DimOrders o;
GO
