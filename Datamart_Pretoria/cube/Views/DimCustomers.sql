/*==================================================================================================
  cube.DimCustomers: vista del cubo tabular de Pretoria
  Muestra: Los clientes, una fila por cliente y direccion de despacho (CustomerCodeX = CL0013765-001),
           con su direccion y coordenadas, su tipo de documento y su giro (giro y subgiro). El giro va
           aqui y no como dimension aparte: los hechos no llevan IdBusinessType. El ubigeo tambien
           va aqui (no hay cube.DimUbigeos ni IdUbigeo en los hechos): el de la direccion del cliente,
           departamento > provincia > distrito. Para contar clientes, contar CustomerCode
           distinto (un cliente con varias direcciones tiene varias filas). Sin telefono ni correo.
  Lee de : dbo.DimCustomers, dbo.DimIDTypes, dbo.DimBusinessType, dbo.DimUbigeos
  Llave  : IdCustomer
  Reglas : conserva la fila 0 ('SIN ...'), porque los hechos apuntan a ella. Sin fechas de carga.
           Sin proveedores (CustomerType 'Proveedor', codigo PM de Goal), salvo que tengan venta o
           pedidos: asi ningun hecho queda sin su cliente.
==================================================================================================*/
CREATE VIEW [cube].[DimCustomers]
AS
SELECT
    c.IdCustomer,
    c.CustomerCode,
    c.CustomerName,
    c.CustomerCodeX,
    c.AddressCode,
    c.CustomerType,
    i.IDTypeCode,
    i.IDTypeName,
    c.IDNumber,
    b.BusinessTypeCode,
    b.BusinessTypeName,
    b.SubBusinessTypeCode,
    b.SubBusinessTypeName,
    c.AddressName,
    c.Latitude,
    c.Longitude,
    u.UbigeoCode,
    u.UbigeoName,
    u.DepartamentName AS DepartmentName,
    u.ProvinceName,
    u.DistrictName,
    c.IsActive
FROM dbo.DimCustomers c
LEFT JOIN dbo.DimIDTypes i
    ON i.IdIDType = c.IdIDType
LEFT JOIN dbo.DimBusinessType b
    ON b.IdBusinessType = c.IdBusinessType
LEFT JOIN dbo.DimUbigeos u
    ON u.IdUbigeo = c.IdUbigeo
WHERE ISNULL(c.CustomerType, '') <> 'Proveedor'
   OR EXISTS (SELECT 1 FROM dbo.Fact_Sales f WHERE f.IdCustomer = c.IdCustomer)
   OR EXISTS (SELECT 1 FROM dbo.Fact_Orders o WHERE o.IdCustomer = c.IdCustomer);
GO
