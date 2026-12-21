/*==================================================================================================
  cube.DimDocuments: vista del cubo tabular de Pretoria
  Muestra: Los comprobantes de venta, con el numero de su pedido (como Roma).
  Lee de : dbo.DimDocuments, dbo.DimOrders
  Llave  : IdDocument
  Reglas : conserva la fila 0 ('SIN ...'), porque los hechos apuntan a ella. Sin fechas de carga.
==================================================================================================*/
CREATE VIEW [cube].[DimDocuments]
AS
SELECT
    d.IdDocument,
    d.DocumentCode,
    d.DocumentType,
    d.Series,
    d.Number,
    d.DocumentDate,
    d.DocumentStatus,
    o.OrderNumber,
    d.IsActive
FROM dbo.DimDocuments d
LEFT JOIN dbo.DimOrders o
    ON o.IdOrder = d.IdOrder;
GO
