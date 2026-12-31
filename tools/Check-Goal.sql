/*==================================================================================================
  Check-Goal.sql: datos maestros de Goal por corregir y pedidos por revisar, solo de Pretoria
                  (company_id = 19). Solo lee.
  Uso   : abrirlo en SSMS contra RBI y ejecutarlo completo (unos 20 segundos).
  Leer  : el primer resultado cuenta los casos; el segundo trae la lista, codigo por codigo (sin los
          casos de mas de 1000 filas, que son de todos los productos).
  Efecto: 1 = cambia los reportes, 2 = dato incompleto.
==================================================================================================*/
USE DW_PRT;
SET NOCOUNT ON;
SET ANSI_WARNINGS OFF;   -- sin avisos de NULL en los COUNT
DECLARE @CompanyId bigint = 19;

DROP TABLE IF EXISTS #Case, #Product, #Customer, #Address, #Seller, #Line;
CREATE TABLE #Case (
    Efecto  tinyint      NOT NULL,
    Tabla   varchar(20)  COLLATE DATABASE_DEFAULT NOT NULL,
    Caso    varchar(60)  COLLATE DATABASE_DEFAULT NOT NULL,
    Codigo  varchar(45)  COLLATE DATABASE_DEFAULT NULL,
    Detalle varchar(260) COLLATE DATABASE_DEFAULT NULL
);

-- Productos
SELECT p.id, TRIM(CONVERT(varchar(30), p.code)) AS Code, TRIM(CONVERT(varchar(200), p.name)) AS Name, p.brand_id, p.cost, p.price, p.weight,
       TRIM(CONVERT(varchar(10), p.sell_product_measure)) AS Unit, p.sell_product_factor AS Pieces,
       COALESCE(NULLIF(TRIM(CONVERT(varchar(60), p.supplier_catalog_code)), ''), NULLIF(TRIM(CONVERT(varchar(60), p.external_code)), '')) AS CodeX,
       COUNT(*) OVER (PARTITION BY UPPER(TRIM(CONVERT(varchar(200), p.name))), p.supplier_id, p.sell_product_factor) AS SameName
INTO #Product
FROM goal.products p
WHERE p.company_id = @CompanyId AND p.status = 'A';

INSERT INTO #Case
SELECT v.Efecto, 'Productos', v.Caso, p.Code, CONCAT(p.Name, ' (', p.Unit, ' x ', CONVERT(int, p.Pieces), ')')
FROM #Product p
CROSS APPLY (VALUES
    (1, IIF(p.brand_id IS NULL, 'Sin marca', NULL)),
    (1, IIF(p.SameName > 1, 'Mismo nombre, proveedor y piezas que otro codigo', NULL)),
    (1, IIF(p.Unit IN ('UND', 'PZA') AND p.Pieces > 1, 'UND o PZA con mas de 1 pieza', NULL)),
    (1, IIF(p.Unit = 'CJA' AND p.Pieces = 1, 'Caja con 1 pieza', NULL)),
    (1, IIF(ISNULL(p.cost, 0) = 0 OR ISNULL(p.price, 0) = 0 OR ISNULL(p.weight, 0) = 0, 'Costo, precio o peso en 0', NULL)),
    (2, IIF(p.CodeX IS NULL, 'Sin codigo del proveedor', NULL)),
    (2, IIF(NOT EXISTS (SELECT 1 FROM goal.product_warehouses w WHERE w.product_id = p.id AND w.company_id = @CompanyId), 'Sin fila en ningun almacen', NULL))
) v (Efecto, Caso)
WHERE v.Caso IS NOT NULL;

-- Clientes (sin los proveedores, codigo PM)
SELECT TRIM(CONVERT(varchar(30), b.customer_code)) AS Code, TRIM(CONVERT(varchar(150), b.name)) AS Name, b.tax_id_type_id AS IdType,
       NULLIF(TRIM(CONVERT(varchar(20), b.tax_id)), '') AS Doc
INTO #Customer
FROM goal.business_partners b
WHERE b.company_id = @CompanyId AND b.status = 'A' AND b.customer_code NOT LIKE 'PM%';

INSERT INTO #Case
SELECT v.Efecto, 'Clientes', v.Caso, c.Code, CONCAT(c.Name, ' (', c.Doc, ')')
FROM (SELECT x.*, COUNT(x.Doc) OVER (PARTITION BY x.Doc) AS SameDoc FROM #Customer x) c
CROSS APPLY (   -- el digito verificador que le toca al RUC
    SELECT (11 - SUM(TRY_CONVERT(int, n.d) * n.w) % 11) % 10 AS Digit
    FROM (VALUES (SUBSTRING(c.Doc, 1, 1), 5), (SUBSTRING(c.Doc, 2, 1), 4), (SUBSTRING(c.Doc, 3, 1), 3), (SUBSTRING(c.Doc, 4, 1), 2),
                 (SUBSTRING(c.Doc, 5, 1), 7), (SUBSTRING(c.Doc, 6, 1), 6), (SUBSTRING(c.Doc, 7, 1), 5), (SUBSTRING(c.Doc, 8, 1), 4),
                 (SUBSTRING(c.Doc, 9, 1), 3), (SUBSTRING(c.Doc, 10, 1), 2)) n (d, w)
) r
CROSS APPLY (VALUES
    (1, IIF(c.SameDoc > 1, 'Documento repetido', NULL)),
    (2, IIF(c.Doc IS NULL, 'Sin documento', NULL)),
    (2, IIF(c.IdType = 1 AND c.Doc NOT LIKE REPLICATE('[0-9]', 8), 'DNI que no tiene 8 digitos', NULL)),
    (2, IIF(c.IdType = 2 AND c.Doc LIKE '[12]0' + REPLICATE('[0-9]', 9), 'Carne de extranjeria con un RUC', NULL)),
    (2, IIF(c.IdType = 3 AND (c.Doc NOT LIKE REPLICATE('[0-9]', 11) OR RIGHT(c.Doc, 1) <> CONVERT(varchar(2), r.Digit)), 'RUC no valido', NULL))
) v (Efecto, Caso)
WHERE v.Caso IS NOT NULL;

INSERT INTO #Case   -- el RUC 10 de una persona lleva su DNI en las posiciones 3 a 10
SELECT 1, 'Clientes', 'Misma persona con dos codigos (DNI y RUC 10)', a.Code, CONCAT(a.Name, ' (', a.Doc, ') = ', b.Code)
FROM #Customer a
INNER JOIN #Customer b ON SUBSTRING(b.Doc, 3, 8) = a.Doc
WHERE a.IdType = 1 AND LEN(a.Doc) = 8 AND b.IdType = 3 AND b.Doc LIKE '10' + REPLICATE('[0-9]', 9);

-- Direcciones de despacho
SELECT CONCAT(TRIM(CONVERT(varchar(30), a.customer_code)), '-', TRIM(CONVERT(varchar(10), a.code))) AS Code, TRIM(CONVERT(varchar(200), a.address)) AS Address,
       NULLIF(TRIM(CONVERT(varchar(10), a.ubigeo_code)), '') AS Ubigeo,
       NULLIF(TRY_CONVERT(float, COALESCE(JSON_VALUE(j.t, '$[0]'), JSON_VALUE(j.t, '$.latitude'))), 0)  AS Lat,
       NULLIF(TRY_CONVERT(float, COALESCE(JSON_VALUE(j.t, '$[1]'), JSON_VALUE(j.t, '$.longitude'))), 0) AS Lon
INTO #Address
FROM goal.business_partner_addresses a
CROSS APPLY (SELECT IIF(ISJSON(a.coordinates) = 1, a.coordinates, NULL) AS t) j
WHERE a.company_id = @CompanyId AND a.address_type = 'S' AND a.status = 'A' AND a.customer_code NOT LIKE 'PM%';

INSERT INTO #Case
SELECT 1, 'Direcciones', v.Caso, a.Code, a.Address
FROM #Address a
CROSS APPLY (VALUES (IIF(a.Ubigeo IS NULL, 'Sin ubigeo', NULL)), (IIF(a.Lat IS NULL OR a.Lon IS NULL, 'Sin coordenadas', NULL))) v (Caso)
WHERE v.Caso IS NOT NULL;

INSERT INTO #Case   -- distancia al punto medio de las direcciones de su distrito (distritos con 5 o mas)
SELECT 1, 'Direcciones', 'Coordenadas a mas de 50 km de su distrito', k.Code, CONCAT(k.Address, ' (', k.Ubigeo, ', ', CONVERT(int, k.Km), ' km)')
FROM (
    SELECT m.*, SQRT(SQUARE((m.Lat - m.MidLat) * 111) + SQUARE((m.Lon - m.MidLon) * 111 * COS(RADIANS(m.Lat)))) AS Km
    FROM (SELECT a.*, COUNT(*) OVER (PARTITION BY a.Ubigeo) AS Addresses,
                 PERCENTILE_CONT(0.5) WITHIN GROUP (ORDER BY a.Lat) OVER (PARTITION BY a.Ubigeo) AS MidLat,
                 PERCENTILE_CONT(0.5) WITHIN GROUP (ORDER BY a.Lon) OVER (PARTITION BY a.Ubigeo) AS MidLon
          FROM #Address a
          WHERE a.Lat IS NOT NULL AND a.Lon IS NOT NULL AND a.Ubigeo IS NOT NULL) m
    WHERE m.Addresses >= 5
) k
WHERE k.Km > 50;

-- Fuerza de ventas
SELECT s.id, TRIM(CONVERT(varchar(100), s.name)) AS Name INTO #Seller FROM goal.sellers s WHERE s.company_id = @CompanyId AND s.status = 'A';

INSERT INTO #Case
SELECT v.Efecto, 'Carteras', v.Caso, TRIM(CONVERT(varchar(30), p.code)), s.Name
FROM goal.portfolios p
LEFT JOIN goal.sales_team_groups g ON g.id = p.sales_team_group_id AND g.company_id = @CompanyId
LEFT JOIN #Seller s ON s.id = p.seller_id
CROSS APPLY (VALUES
    (1, IIF(p.customer_channel_id IS NULL, 'Sin canal', NULL)),
    (1, IIF(g.status = 'A' AND (s.id IS NULL OR s.Name LIKE '-Ning%'), 'Sin vendedor, con su mesa activa', NULL)),
    (2, IIF(g.status = 'I', 'Activa, con su mesa inactiva', NULL)),
    (2, IIF(p.territory_id IS NULL, 'Sin territorio', NULL))
) v (Efecto, Caso)
WHERE p.company_id = @CompanyId AND p.status = 'A' AND v.Caso IS NOT NULL;

INSERT INTO #Case
SELECT 1, 'Mesas', 'Activa y sin supervisor', TRIM(CONVERT(varchar(30), g.code)), CONVERT(varchar(100), g.name)
FROM goal.sales_team_groups g
WHERE g.company_id = @CompanyId AND g.status = 'A' AND g.supervisor_id IS NULL;

INSERT INTO #Case
SELECT 2, 'Vendedores', 'Activo y sin cartera', CONVERT(varchar(20), s.id), s.Name
FROM #Seller s
WHERE s.Name NOT LIKE '-Ning%'
  AND NOT EXISTS (SELECT 1 FROM goal.portfolios p WHERE p.seller_id = s.id AND p.company_id = @CompanyId AND p.status = 'A');

INSERT INTO #Case
SELECT 2, 'Empleados', v.Caso, TRIM(CONVERT(varchar(20), e.dni_number)), CONVERT(varchar(150), e.full_name)
FROM goal.employees e
CROSS APPLY (VALUES (IIF(e.employee_position_id IS NULL, 'Sin cargo', NULL)), (IIF(e.branch_id IS NULL, 'Sin sede', NULL))) v (Caso)
WHERE e.company_id = @CompanyId AND e.status = 'A' AND v.Caso IS NOT NULL;

-- Promociones
INSERT INTO #Case
SELECT v.Efecto, 'Promociones', v.Caso, CONVERT(varchar(30), p.promotion_number), CONVERT(varchar(200), p.name)
FROM goal.promotions p
CROSS APPLY (VALUES
    (1, IIF(p.promo_bonification_type = 'D' AND p.promo_factor = 'C' AND ISNULL(p.discount_percent, 0) = 0, 'Descuento de una escala sin porcentaje', NULL)),
    (2, IIF(p.status = 'A' AND CONVERT(date, p.end_date) < CONVERT(date, GETDATE()), 'Activa y ya vencida', NULL))
) v (Efecto, Caso)
WHERE p.company_id = @CompanyId AND v.Caso IS NOT NULL;

-- Pedidos no anulados
SELECT o.order_number AS OrderCode, o.order_status AS OrderStatus, o.order_date AS OrderDate, l.line_total AS Total,
       ISNULL(NULLIF(l.conversion_factor, 0), 1) AS Pieces, l.cost_price / ISNULL(NULLIF(l.conversion_factor, 0), 1) AS CostPiece,
       TRIM(CONVERT(varchar(20), p.code)) AS Code, TRIM(CONVERT(varchar(150), p.name)) AS Name, ISNULL(NULLIF(p.sell_product_factor, 0), 1) AS ProductPieces
INTO #Line
FROM goal.orders o
INNER JOIN goal.order_lines l ON l.order_id = o.id AND l.company_id = @CompanyId AND l.status = 'A' AND l.deleted_at IS NULL
INNER JOIN goal.products p ON p.id = l.product_id AND p.company_id = @CompanyId
WHERE o.company_id = @CompanyId AND o.status = 'A' AND o.deleted_at IS NULL AND ISNULL(o.is_draft, 'N') <> 'Y'
  AND o.order_type IN ('PV', 'SALE', 'RETURN') AND o.order_status <> 'CANCELLED';

INSERT INTO #Case
SELECT 1, 'Pedidos', 'Abierto hace mas de 3 dias (ni facturado ni anulado)', CONVERT(varchar(20), l.OrderCode),
       CONCAT(l.OrderStatus, ' desde el ', CONVERT(char(10), l.OrderDate, 103), ', ', CONVERT(decimal(18, 2), SUM(l.Total)), ' sin IGV')
FROM #Line l
WHERE l.OrderStatus <> 'INVOICED' AND l.OrderDate < DATEADD(DAY, -3, CONVERT(date, GETDATE()))
GROUP BY l.OrderCode, l.OrderStatus, l.OrderDate;

INSERT INTO #Case
SELECT 1, 'Productos', v.Caso, s.Code, v.Detalle
FROM (SELECT l.Code, l.Name, l.ProductPieces, COUNT(*) AS Lines, SUM(l.Total) AS Total, MAX(ISNULL(l.CostPiece, 0)) AS MaxCost,
             MAX(IIF(l.Pieces > 1 AND l.Pieces <> l.ProductPieces, l.Pieces, NULL)) AS OtherPieces
      FROM #Line l WHERE l.Total > 0 GROUP BY l.Code, l.Name, l.ProductPieces) s
CROSS APPLY (VALUES
    (IIF(s.MaxCost = 0, 'Se vende y nunca trae costo', NULL), CONCAT(s.Name, ' (', s.Lines, ' lineas, ', CONVERT(decimal(18, 2), s.Total), ')')),
    (IIF(s.OtherPieces IS NOT NULL, 'Se vende en cajas de otras piezas que las de su ficha', NULL),
     CONCAT(s.Name, ' (se vende de ', CONVERT(int, s.OtherPieces), ' y la ficha dice ', CONVERT(int, s.ProductPieces), ')'))
) v (Caso, Detalle)
WHERE v.Caso IS NOT NULL;

INSERT INTO #Case   -- habitual = la mediana del costo por pieza del producto
SELECT 1, 'Pedidos', 'Costo de mas de 3 veces o menos de 1/3 del habitual', CONCAT(c.OrderCode, ' ', c.Code),
       CONCAT(c.Name, ' (', CONVERT(decimal(18, 4), c.CostPiece), ' por pieza; lo habitual es ', CONVERT(decimal(18, 4), c.Median), ')')
FROM (SELECT l.*, PERCENTILE_CONT(0.5) WITHIN GROUP (ORDER BY l.CostPiece) OVER (PARTITION BY l.Code) AS Median FROM #Line l WHERE l.CostPiece > 0) c
WHERE c.CostPiece > 3 * c.Median OR c.CostPiece < c.Median / 3;

-- 1. Los casos, con tres ejemplos
SELECT x.Efecto, x.Tabla, x.Caso, COUNT(*) AS Casos, STRING_AGG(IIF(x.Fila <= 3, x.Codigo, NULL), ', ') WITHIN GROUP (ORDER BY x.Fila) AS Ejemplos
FROM (SELECT c.*, ROW_NUMBER() OVER (PARTITION BY c.Tabla, c.Caso ORDER BY c.Codigo) AS Fila FROM #Case c) x
GROUP BY x.Efecto, x.Tabla, x.Caso
ORDER BY x.Efecto, x.Tabla, Casos DESC;

-- 2. La lista, codigo por codigo
SELECT x.Efecto, x.Tabla, x.Caso, x.Codigo, x.Detalle
FROM (SELECT c.*, COUNT(*) OVER (PARTITION BY c.Tabla, c.Caso) AS Casos FROM #Case c) x
WHERE x.Casos <= 1000
ORDER BY x.Efecto, x.Tabla, x.Caso, x.Codigo;
