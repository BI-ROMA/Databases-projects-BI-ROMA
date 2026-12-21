/*==================================================================================================
  cube.DimSalesHeads: vista del cubo tabular de Pretoria
  Muestra: Los jefes de venta.
  Lee de : dbo.DimSalesHeads
  Llave  : IdSalesHead
  Reglas : conserva la fila 0 ('SIN ...'), porque los hechos apuntan a ella. Sin fechas de carga.
==================================================================================================*/
CREATE VIEW [cube].[DimSalesHeads]
AS
SELECT
    h.IdSalesHead,
    h.SalesHeadCode,
    h.SalesHeadName,
    h.SalesHeadNameShort,
    h.IsActive
FROM dbo.DimSalesHeads h;
GO
