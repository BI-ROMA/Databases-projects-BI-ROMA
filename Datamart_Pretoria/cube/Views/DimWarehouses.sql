/*==================================================================================================
  cube.DimWarehouses: vista del cubo tabular de Pretoria
  Muestra: Los almacenes.
  Lee de : dbo.DimWarehouses
  Llave  : IdWarehouse
  Reglas : conserva la fila 0 ('SIN ...'), porque los hechos apuntan a ella. Sin fechas de carga.
==================================================================================================*/
CREATE VIEW [cube].[DimWarehouses]
AS
SELECT
    w.IdWarehouse,
    w.WarehouseCode,
    w.WarehouseName,
    w.WarehouseNameShort,
    w.Active
FROM dbo.DimWarehouses w;
GO
