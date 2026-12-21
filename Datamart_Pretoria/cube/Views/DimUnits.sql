/*==================================================================================================
  cube.DimUnits: vista del cubo tabular de Pretoria
  Muestra: Las unidades de medida de la linea de pedido o venta y de almacen del stock.
  Lee de : dbo.DimUnits
  Llave  : IdUnit
  Reglas : conserva la fila 0 ('SIN ...'), porque los hechos apuntan a ella. Sin fechas de carga.
==================================================================================================*/
CREATE VIEW [cube].[DimUnits]
AS
SELECT
    u.IdUnit,
    u.UnitCode,
    u.UnitName,
    u.IsActive
FROM dbo.DimUnits u;
GO
