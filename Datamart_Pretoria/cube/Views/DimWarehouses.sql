/*==================================================================================================
  cube.DimWarehouses: vista del cubo tabular de Pretoria
  Muestra: La fila 0 y los almacenes principales: los de cada sede en DimBranches.IdWarehouse.
           Los demas (danados, devoluciones, faltantes, transito, etc.) no entran al modelo.
  Lee de : dbo.DimWarehouses, dbo.DimBranches
  Llave  : IdWarehouse
  Reglas : conserva la fila 0 ('SIN ...'), porque los hechos apuntan a ella. Sin fechas de carga.
           No mira si la sede esta activa, para que la historia de una sede cerrada no quede huerfana.
==================================================================================================*/
CREATE VIEW [cube].[DimWarehouses]
AS
SELECT
    w.IdWarehouse,
    w.WarehouseCode,
    w.WarehouseName,
    w.WarehouseNameShort,
    w.Active
FROM dbo.DimWarehouses w
WHERE w.IdWarehouse = 0
   OR EXISTS (SELECT 1 FROM dbo.DimBranches b WHERE b.IdWarehouse = w.IdWarehouse);
GO
