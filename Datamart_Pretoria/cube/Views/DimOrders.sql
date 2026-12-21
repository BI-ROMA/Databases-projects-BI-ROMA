/*==================================================================================================
  cube.DimOrders: vista del cubo tabular de Pretoria
  Muestra: Los pedidos.
  Lee de : dbo.DimOrders
  Llave  : IdOrder
  Reglas : conserva la fila 0 ('SIN ...'), porque los hechos apuntan a ella. Sin fechas de carga.
==================================================================================================*/
CREATE VIEW [cube].[DimOrders]
AS
SELECT
    o.IdOrder,
    o.OrderCode,
    o.OrderNumber,
    o.OrderType,
    o.OrderStatus,
    o.OrderSource,
    o.OrderDate,
    o.DeliveryDate,
    o.IsActive
FROM dbo.DimOrders o;
GO
