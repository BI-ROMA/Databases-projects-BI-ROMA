/*==================================================================================================
  cube.DimWarehouses: vista del cubo tabular de Pretoria
  Muestra: La fila 0 y los almacenes principales (IsMain = 'Y': el de cada sede en
           DimBranches.IdWarehouse). Los demas (danados, devoluciones, faltantes, transito, etc.) no
           entran al modelo. IsMain es 'Y' en todas las filas de la vista salvo la fila 0 ('N').
  Lee de : dbo.DimWarehouses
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
    w.Active,
    w.IsMain
FROM dbo.DimWarehouses w
WHERE w.IdWarehouse = 0
   OR w.IsMain = 'Y';
GO
