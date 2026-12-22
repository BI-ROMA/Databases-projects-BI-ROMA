/*==================================================================================================
  cube.DimCustomers: vista del cubo tabular de Pretoria
  Muestra: Los clientes, con su tipo de documento y su giro (giro y subgiro). El giro va aqui y no
           como dimension aparte: los hechos no llevan IdBusinessType. El ubigeo va en
           cube.DimUbigeos, relacionado con los hechos.
  Lee de : dbo.DimCustomers, dbo.DimIDTypes, dbo.DimBusinessType
  Llave  : IdCustomer
  Reglas : conserva la fila 0 ('SIN ...'), porque los hechos apuntan a ella. Sin fechas de carga.
==================================================================================================*/
CREATE VIEW [cube].[DimCustomers]
AS
SELECT
    c.IdCustomer,
    c.CustomerCode,
    c.CustomerName,
    c.CustomerType,
    i.IDTypeCode,
    i.IDTypeName,
    c.IDNumber,
    b.BusinessTypeCode,
    b.BusinessTypeName,
    b.SubBusinessTypeCode,
    b.SubBusinessTypeName,
    c.IsActive
FROM dbo.DimCustomers c
LEFT JOIN dbo.DimIDTypes i
    ON i.IdIDType = c.IdIDType
LEFT JOIN dbo.DimBusinessType b
    ON b.IdBusinessType = c.IdBusinessType;
GO
