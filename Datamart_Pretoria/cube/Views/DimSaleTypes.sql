/*==================================================================================================
  cube.DimSaleTypes: vista del cubo tabular de Pretoria
  Muestra: El tipo de venta (interna u oficina / externa).
  Lee de : dbo.DimSaleTypes
  Llave  : IdSaleType
  Reglas : conserva la fila 0 ('SIN ...'), porque los hechos apuntan a ella. Sin fechas de carga.
==================================================================================================*/
CREATE VIEW [cube].[DimSaleTypes]
AS
SELECT
    s.IdSaleType,
    s.SaleTypeCode,
    s.SaleType,
    s.SaleComment
FROM dbo.DimSaleTypes s;
GO
