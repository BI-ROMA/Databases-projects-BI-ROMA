# DATABASE PROJECTS

Proyectos de base de datos del area de BI: SQL Server 2022, proyectos SDK (Microsoft.Build.Sql),
publicados en el servidor **RBI**. Se trabaja en espanol con el usuario.

| Carpeta | Base (en RBI salvo que se diga otro servidor) | Que es |
|---|---|---|
| `DW_SR3` | DW_SR3 | Copia de SAP (esquema `sap`) y tablas intermedias (`dw`) |
| `Datamart_Roma` | Datamart_Roma | Datamart de Roma; lee DW_SR3 |
| `DW_PRT` | DW_PRT | Copia de Goal que carga Airbyte (esquema `goal`) y tablas intermedias (`dw`: Orders, Sales, Stock, y Goals, las cuotas que se cargan a mano) |
| `Datamart_Pretoria` | Datamart_Pretoria | Datamart de Pretoria; lee DW_PRT (referencia de proyecto) |
| `Extractors` | Extractors, en el servidor 192.168.2.53 | Tablas que se envian a cada proveedor, un esquema por proveedor. Los de Roma leen `BI.Datamart_Roma`; los de Pretoria (`prt_<proveedor>`, hoy `prt_alicorp` y `prt_romex`) leen `BI.Datamart_Pretoria` |
| `tools` | - | Scripts de PowerShell para compilar, comparar y desplegar (ver abajo) |

**Alcance de Claude: solo `DW_PRT`, `Datamart_Pretoria` y `tools`.** `DW_SR3` y `Datamart_Roma` se leen
como referencia, pero no se cambian: ni sus archivos, ni sus bases, objetos o jobs en RBI (regla del usuario).
Tampoco se tocan Datamart_Valeca ni DW_VAL, que estan en RBI y no son de este repositorio.
`Extractors` tampoco: los esquemas `prt_alicorp` (2026-12-21) y `prt_romex` (2026-12-28) los creo Claude con un permiso puntual del usuario;
cualquier otro cambio en esa carpeta o en esa base necesita permiso de nuevo. Su horario lo maneja el usuario.
Las tablas `prt_<proveedor>` son identicas a las del proveedor en Roma (mismas tablas, columnas, largos, nulos,
fila de titulos y formato de numeros y fechas), aunque Pretoria no tenga el dato (compras: solo la fila de
titulos): el envio es un paquete SSIS que se cae con cualquier diferencia. Se comprueba con `Compare-Extractor.ps1`.

Pretoria copia la arquitectura y los nombres de Roma. Antes de crear algo en Pretoria, mirar como
lo resuelve Roma y hacerlo igual, salvo que el usuario decida otra cosa.

## Como se trabaja un cambio

1. Cambiar los archivos del proyecto. El proyecto es la fuente de verdad: lo que se publica sale de ahi.
   **El esquema `dbo` no pierde tablas ni columnas** salvo que el usuario lo pida (regla del usuario, 2026-12-22):
   los cambios para el modelo se hacen en las vistas `cube` y en SSAS. Antes de proponer quitar algo de `dbo`,
   avisar al usuario y esperar su decision.
2. Compilar: `.\tools\Build-Project.ps1` (por defecto Datamart_Pretoria, que compila tambien DW_PRT).
   Compila en una copia en `%TEMP%`, no dentro de OneDrive. Debe dar 0 errores. Las advertencias conocidas no
   son errores: SQL71502 por `sp_set_session_context` (3 por cada SP de dimension) y `sp_executesql`,
   SQL71558 en `sp_Update_DimDates` y el aviso de version nueva de Microsoft.Build.Sql.
3. **Publicar o cambiar algo en RBI (objetos, datos, jobs) solo con la aprobacion explicita del usuario**
   para ese cambio. Es lo unico que necesita permiso; las consultas de solo lectura no.
4. Desplegar con un script de PowerShell que use `tools\RbiTools.psm1`:
   - Primero **ensayo**: todo dentro de una transaccion, con consultas de control, y ROLLBACK.
   - Despues **real**: lo mismo con COMMIT.
   - Los SP, triggers, funciones y vistas se aplican desde el archivo del proyecto con `Invoke-SqlFile`
     (los pasa a CREATE OR ALTER). Los cambios de tabla y los datos de una sola vez se escriben en el script.
   - Antes de cambiar nada, `Wait-JobWindow` espera a que no corra ningun job y a estar fuera de sus horarios.
   - La identidad no vuelve con ROLLBACK: si el ensayo inserta filas, el real reajusta con `DBCC CHECKIDENT`.
   - Cambiar el orden de las columnas obliga a rehacer la tabla, como SSDT: copia a una #temporal, DROP,
     `Invoke-SqlFile -NotMatch 'FOREIGN\s+KEY'`, INSERT con `IDENTITY_INSERT`, y las FKs al final con
     `-Match 'FOREIGN\s+KEY'`. Las FKs que apuntan a la tabla se borran antes y se vuelven a crear.
5. Comprobar con `.\tools\Compare-Project.ps1` que el proyecto y RBI quedaron iguales (sale 0 si todo esta igual).
6. Git: Claude hace add, commit y push a `main` sin preguntar. Solo los archivos del cambio; nunca `bin/` ni `obj/`.

Acceso a RBI: autenticacion de Windows. No hay sqlcmd ni sqlpackage; todo va por System.Data.SqlClient
desde Windows PowerShell 5.1, partiendo los archivos por las lineas `GO`.
DW_PRT y Datamart_Pretoria estan en recuperacion SIMPLE y PAGE_VERIFY CHECKSUM, como las de Roma; las opciones van en
los `.sqlproj`. DW_PRT no se respalda (decision del usuario, 2026-12-30): es de paso y todo vuelve con Airbyte y los SP,
salvo las cuotas (`dw.Goals`), que se cargan otra vez desde el archivo del area comercial.
El servidor de Extractors (192.168.2.53) no esta en el dominio: se entra con un login SQL que el usuario guarda
cifrado en `$env:USERPROFILE\extractors-sql.cred` (`Get-Credential | Export-Clixml ...`) y se pasa con `-Credential`.

## Convenciones

- Nombres de objetos (tablas, columnas, SP, indices) en ingles y simples. Comentarios y textos de las
  filas vacias (`'SIN ...'`) en espanol.
- Montos: terminan en `ExIGV` (sin IGV) o `IncIGV` (con IGV): `TotalSaleExIGV`, `TotalSaleIncIGV`. Su impuesto va aparte y se
  llama `Tax` + el nombre del campo: `TotalSaleExIGV` + `TaxTotalSale` = `TotalSaleIncIGV`. El precio de lista es `PriceExIGV` /
  `PriceIncIGV` y el costo por pieza, `CostExIGV` / `CostIncIGV`. Decision del usuario (2026-12-31), que prefiere nombres cortos;
  vale para las tablas, vistas y SP de Pretoria. `dw.Sales` y `Fact_Sales` pasan a estos nombres en su revision; hasta entonces
  tienen `PriceBefDiscExIGV`, `Cost` e `IGVPercent`. Roma sigue con `TotalSaleWithoutIGV`, `TotalSaleWithIGV` y
  `PriceBeforeDiscount`.
- Archivos .sql en ASCII (sin tildes ni enies) y con fin de linea CRLF.
- Todo SP lleva un comentario de cabecera que dice que hace, de donde lee y las reglas que aplica.
- Lo que no se compila (la carpeta `Jobs` y el login de `Security`): en el .sqlproj con `<Build Remove>` y
  `<None Include>`. El resto de `Security` (p. ej. el esquema `cube`) si se compila.
- Dimensiones:
  - La fila 0 es "sin dato" (`'SIN ...'`). Lo que no cruza va a 0.
  - Lo que deja de venir activo queda con `IsActive = 'I'`; nunca se borra.
  - Solo se actualiza la fila que cambio (comparacion con INTERSECT).
  - Toda dimension lleva un indice unico en su llave de negocio (`PK_<Tabla>_<Llave>`) y, si tiene `IsActive`, un
    CHECK `CK_<Tabla>_IsActive` ('A' o 'I', sin NULL). `DimDocuments` todavia no tiene el CHECK.
  - Antes del paso 1, `sp_Update_AllDimensions` valida las 19 tablas de Goal que leen las dimensiones: si una esta vacia,
    tiene menos de la mitad de las filas activas de su dimension o tiene dos cargas de Airbyte a la vez
    (`_airbyte_generation_id`), se detiene sin tocar nada, deja el motivo en `DimXProcessETL` (paso 0) y el job falla; la
    corrida siguiente lo reintenta. Si Goal bajo tanto a proposito, correrlo una vez con `@ValidateGoal = 0`.
    Una dimension nueva que lee otra tabla de Goal la agrega a esa lista.
  - Los campos que se corrigen a mano (p. ej. `SupplierNameShort`) el SP solo los llena si estan en NULL.
    Excepcion: el nombre corto de personas (`SellerNameShort`, `SupervisorNameShort`) sale siempre de Goal: nombre y
    primer apellido (`first_name` + `last_name` de `goal.employees`: `JORGE BURGA`); el vendedor sin ficha de empleado
    (cruce por login) usa las dos primeras palabras de su nombre. El de los jefes, que se llenan a mano, va igual.
  - Cada dimension que carga un SP, y lo que se llena a mano (`DimSalesHeads` y los feriados de `DimCalendar`), tiene un trigger
    `trg_<Tabla>_log` que deja el antes y el despues en `DimXProcessLOG`. No lo llevan `DimDates` (se calcula),
    `DimOrders` y `DimDocuments` (van con su hecho), `DimHistoryPortfolios` (ya es la historia) ni las tablas fijas.
    Los SP ponen su `RunId` con `sp_set_session_context N'RunId'`; un cambio sin RunId es una correccion a mano.
- Hechos: cada carga reemplaza el periodo entero (`@Period` = 'YYYYMM'); los jobs cargan el mes anterior y el actual.
  Si la tabla `dw` no tiene datos del periodo, el SP avisa con RAISERROR de nivel 10 y no borra nada.
  `dw.sp_Update_Orders` valida Goal antes de cargar: si una de sus tablas esta vacia o tiene dos cargas de Airbyte a la
  vez, o si el periodo trae menos de la mitad de las lineas que ya habia, se detiene sin tocar nada (error 50021), el job
  falla y la corrida siguiente lo reintenta. Si Goal bajo tanto a proposito, correrlo una vez con `@ValidateGoal = 0`.
  `dw.sp_Update_Sales` todavia no valida.
- Cuotas (`Fact_Goals`): la cuota del mes por sede y proveedor (y clase, si hace falta: `dw.Goals.ClassCode`,
  p. ej. Nestle AL y Purina MA) se carga a mano en `DW_PRT.dw.Goals` desde el archivo del area comercial; los
  codigos del archivo se cruzan por nombre con los de Goal. `sp_Update_Fact_Goals @Period` la reparte por
  cartera y producto segun la venta sin IGV del mes anterior (si no hay, la del mismo mes); la cuota de un
  proveedor sin venta en su sede va por la venta total de la sede y la mezcla de productos del proveedor en las
  otras sedes (producto 0 solo si no vendio en ninguna). No va en ningun job. `cube.Fact_Goals` solo expone
  `GoalxLine` (sin `GoalTotal` ni `SaleFactor`). La cuota no tiene unidad: por unidad se analiza con la del
  producto (`cube.DimProducts`); la unidad de cada renglon de venta o pedido queda solo en las tablas. La cuota
  llega a la linea (nivel 4) porque se reparte por producto.
- Lecturas de Goal (esquema `goal`): `company_id = 19` (`DECLARE @CompanyId bigint = 19`), `status = 'A'`
  y `deleted_at IS NULL` en las tablas que tienen esas columnas.
- `CreateDate` y `UpdateDate` son DATETIME y, si el dato viene de Goal, salen de `created_at` y `updated_at`.
  Van siempre al final de la tabla, en ese orden (en Pretoria; Roma no se cambia).
- Las unidades de medida se guardan como Id de `DimUnits` (`IdUnit`, `IdUnitMax`, `IdUnitMin`), cruzadas por
  codigo; lo que no cruza va a 0 'SIN UNIDAD'.
- Codigo del proveedor (`DimProducts.ProductCodeX`): `supplier_catalog_code` y, si viene vacio, `external_code` (regla del
  usuario). Goal todavia trae los dos vacios para Pretoria; cuando los llene, el job los toma solo y los extractores
  (`COD_MATERIAL_PROVEEDOR` / `MATERIAL_PROVEEDOR`) empiezan a enviarlos.
- Contenido (`DimProducts.ProductContent`): Goal no lo tiene, sale del nombre. Es la primera medida (numero + GR, ML,
  KG, LT, MT u OZ: `400 ML`, `1.3 KG`; en un pack, la del producto principal) o, si no hay, el primer conteo `x N`
  (`3 UND`, `4 ROLLOS`); sin ninguno, NULL ('SIN CONTENIDO' en el cubo). El SP solo lo llena si esta en NULL.
- Promociones (`DimPromotions`): una fila por promocion de `goal.promotions` (todas, activas e inactivas), con
  `promotion_number` de codigo. Tipo 'BONIFICACION' / 'DESCUENTO' (`promo_bonification_type` P / D), condicion
  'POR PRODUCTO' / 'POR MONTO' (`promo_type`), escalas 'UNA' / 'VARIAS' (`promo_factor`), vigencia, proveedor y el
  estado de Goal (`promo_status`); en `cube.DimPromotions` el proveedor va como texto. Goal no trae fechas de las
  promociones: `CreateDate` es el alta de la fila y `UpdateDate` lo pone el trigger. Las lineas de Goal guardan la
  promocion por su uuid (`goal.promotions.uuid`), tanto en descuentos como en bonificaciones: `dw.sp_Update_Orders` lo
  cambia por el codigo. La linea con varias promociones de descuento va a la fila fija 'PROMOCIONES MULTIPLES' (codigo
  'MULTIPLE', la crea el SP). `Fact_Orders.PromotionList` guarda, en toda linea con promocion o bonificacion, un JSON con el
  codigo, el uuid, el porcentaje y el descuento sin IGV de cada una (decision del usuario, 2026-12-31). `IsPromotion` es el
  padre (decision del usuario): vale 1 si la linea trae promocion o es bonificacion, asi que la bonificacion lleva las dos
  marcas; solo promociones = `IsPromotion` 1 e `IsBonus` 0. Las ventas van todavia a 0 'SIN PROMOCION', hasta la revision
  de `Fact_Sales`.
- Pedidos (`DimOrders`): el codigo (`OrderCode`) es `order_number` de Goal (`200000537`; regla del usuario, 2026-12-30), no
  `order_code` (`111019-2612-200000537-8`), que no se guarda. `dw.Orders` y `dw.Sales` llevan el mismo codigo. El numero es
  unico en la empresa: si Goal repitiera uno, `sp_Update_DimOrders` se detiene sin tocar nada. Anulacion: codigo (`NO_STOCK`,
  `MASS_CANCEL`...), motivo (el texto de Goal) y fecha (`cancelled_at`); en el cubo, el anulado que no trae codigo o motivo
  sale 'SIN CODIGO' / 'SIN MOTIVO' y el pedido no anulado queda en blanco. `cube.DimOrders` muestra tambien la hora en que
  se tomo (`OrderHour`, de `created_at`).
- Lineas de pedido (`dw.Orders` y `Fact_Orders`; decisiones del usuario, 2026-12-30). Las reglas estan en `dw.sp_Update_Orders`:
  - `UnitMaxQuantity` = cajas o paquetes y `UnitMinQuantity` = piezas. Lo vendido en cajas pasa a piezas con las piezas de la
    linea; lo vendido en piezas, a cajas con las piezas por caja de la ficha del producto. `Pieces` son las piezas de la unidad
    vendida (suelto = 1; una caja de 40 = 40); las de la caja del producto estan en `DimProducts.Pieces` (decision del
    usuario, 2026-12-31).
  - Precio (decision del usuario, 2026-12-31): uno solo, el de lista (`unit_price` de Goal, antes de descuentos), siempre por
    pieza: `PriceExIGV` (el mismo dato que `PriceBefDiscExIGV` de `Fact_Sales`) y `PriceIncIGV`. Tener ademas el precio por
    caja (cuatro columnas) confundia: en el cubo sale al dividir piezas x precio entre las cajas. Goal trae las
    bonificaciones con precio 0: llevan el precio y el IGV del mismo producto en el pedido o, si no esta, los habituales del
    mes (la mediana por pieza); el producto que no se vendio queda en 0.
  - Impuesto (decision del usuario, 2026-12-31): `TaxPercent` va despues de `Pieces`, y los cuatro montos juntos, despues del
    costo: `TaxPrice` y `TaxCost` por pieza, `TaxTotalSale` y `TaxTotalCost` de la linea. Goal solo trae el de la venta
    (`tax_amount`); los otros se calculan con el `tax_percent` de la propia linea, nunca con un 18 % fijo: lo exonerado
    (`EXE_IGV`) tiene impuesto 0 y el mismo monto con y sin IGV. En la bonificacion el porcentaje es el del producto en sus
    ventas, porque Goal marca con 0 % o `EXE_IGV` regalos de productos que pagan 18 %.
  - Descuentos, al final de la tabla: `DiscountPercentP`, `DiscountPExIGV` y `DiscountPIncIGV` llevan todo lo que Goal resto en
    la linea, por promocion o no; en la bonificacion, 100 % y el valor de lo regalado, como Roma. Se separan por la marca
    (`IsPromotion`, `IsBonus`). Antes eran seis columnas, con las de promocion aparte: el usuario pidio juntarlas (2026-12-31).
    En todas las lineas, piezas x precio - `DiscountPExIGV` = venta sin IGV; mas `TaxTotalSale` = venta con IGV.
    `DiscountF` es el descuento financiero (el de la cabecera): en 0 hasta que el usuario lo revise. Cuando Goal lo aplica, ya
    viene dentro del descuento de la linea (pedido 200033845).
  - Falta de stock (`UnitMaxNoStock`, `UnitMinNoStock`, `NoStockExIGV`, `NoStockIncIGV`): lo pedido que no se atendio.
    La linea que Goal quito (`deleted_at` con `reprocess_removed_reason` = 'NO_STOCK') entra con cantidad y venta 0, y la
    que bajo de cantidad lleva lo que falto. La quitada sin ese motivo es una edicion del pedido y no entra. Los conteos
    por producto (cobertura) filtran `UnitMinQuantity` distinta de 0.
  - Costo: el de Goal; si no lo trae, el habitual del producto en el mes (la mediana por pieza) o, si no hay, el del mes
    vecino. `CostExIGV` y `CostIncIGV` son por pieza; `TotalCostExIGV` y `TotalCostIncIGV`, de la linea. Las bonificaciones van
    con costo total 0, como en Roma.
  - La cantidad sale de `quantity`, no de `invoiced_quantity`, que esta en 0 en lo no facturado y doble en lo que Goal
    facturo dos veces.
  - `Fact_Sales` todavia no lleva el precio ni el costo por pieza con IGV, los cuatro impuestos, el descuento de promocion
    dentro de `DiscountP`, el valor de las bonificaciones, `PromotionList`, el costo completado ni este orden de columnas; todo
    va en su revision (decision del usuario, 2026-12-31). Su
    `PriceBefDiscExIGV`, `TotalSaleExIGV` y `DiscountFExIGV` los leen los extractores de ventas de Alicorp y Romex
    (`prt_<proveedor>.sp_Extractor_Sales`): cambiarles el nombre obliga a publicar tambien esos dos SP.
- Dias de visita (`DimVisitDay`): el nombre se arma desde el codigo, en mayuscula y sin tildes (`MARTES Y JUEVES`,
  `LUNES A SABADO`), y `VisitDayNameShort` con la inicial de cada dia (L M X J V S D; miercoles = X): `M-J`.
- Supervisores (`DimSupervisors`): los carga `sp_Update_DimSupervisors` desde `goal.employees` con el cargo
  `SUPERVISOR_VENTAS` (`goal.employee_positions`), cruzados por DNI, con codigo propio (`SUP001`...; el nuevo toma el
  siguiente). Nombre (apellidos y nombre), nombre corto (nombre y primer apellido), login, documento, telefono y
  correo salen de Goal. Sin el cargo o dado de baja en Goal queda con 'I'. Goal no dice de que jefe depende: el jefe
  (`IdSalesHead`) se cambia a mano y el nuevo entra con `JV001` (Id 1, valor por defecto). El supervisor de la mesa
  (`DimTeams.IdSupervisor`) sale de Goal en cada corrida de `sp_Update_DimTeams`: `sales_team_groups.supervisor_id` =
  `employees.user_id`, cruzado por DNI con `DimSupervisors`; sin asignar, o con alguien que no es supervisor, va a
  0 'SIN SUPERVISOR' y el SP lo avisa. Las mesas inactivas de Goal tambien se cargan, con 'I'. No hay fila GENERAL
  (se borro el 2026-12-29 a pedido del usuario) y ese dia se renumeraron los Id: SUP001 a SUP006 = 1 a 6, JV001 = 1.
  `sp_Update_DimSupervisors` avisa de mesas con un supervisor inactivo y de supervisores sin mesa.
  La cartera (`DimPortfolios`) guarda tambien `IdSupervisor` (el de su mesa), `IdSalesHead` (el jefe de ese
  supervisor) y `SellerIsActive` (el estado de su vendedor); los calcula `sp_Update_DimPortfolios` en cada corrida
  y la foto del mes (`DimHistoryPortfolios`) los toma de ahi. No se cambian a mano en la cartera. La cartera conserva
  su mesa aunque la mesa este inactiva, y entonces queda con 'I' (aunque Goal la tenga activa).
  Jefes de venta (`DimSalesHeads`): se llenan a mano desde la estructura del area comercial, con codigo propio
  (`JV001`...), login de `goal.sellers` y DNI y correo corporativo de su ficha de empleado en Goal.
- Clasificacion (`DimClassifications`): solo las de nivel 4 de Goal (la linea, que es la del producto), con sus
  niveles en columnas: clase (1, `ClassCode`) > familia (2, `FamilyCode`) > subfamilia (3, `SubfamilyCode`) >
  linea (4, `LineCode`, la llave). Un producto con una clasificacion de otro nivel va a 0.
- Territorio (`DimTerritories`): la zona de venta de la mesa (`FER-CHI-CEN` -> `CHI-CEN`), no `goal.territories`.
  Los hechos llevan `IdTerritory` (el de su mesa) e `IdUbigeo` (el de la direccion del cliente). En el cubo,
  `cube.DimTerritories` es la jerarquia zona > sede (`ZoneName` > `TerritoryName`; `ZoneCode` = codigo de la sede).
- Clientes (`DimCustomers`): una fila por cliente y direccion de despacho (`goal.business_partner_addresses`,
  `address_type = 'S'`), como Roma. Llave `CustomerCodeX` = `CustomerCode-AddressCode` (`CL0013765-001`, como
  Goal en pedidos y facturas); el cliente sin direccion lleva una fila 001 sin direccion. Direccion, coordenadas,
  telefono y ubigeo salen de la direccion (el ubigeo, si no lo trae, del ultimo pedido a esa direccion y, si no, el de su 001). `dw.Sales`
  y `dw.Orders` guardan el domicilio en `AddressCode` y los hechos van a la fila de esa direccion (si no esta,
  a la activa de menor codigo, la 001). En el modelo, los clientes se cuentan por `CustomerCode` distinto.
  Goal guarda a los proveedores (codigo PM) con los clientes: quedan con `CustomerType` 'Proveedor' y
  `cube.DimCustomers` no los muestra, salvo que tengan venta o pedidos.
- Feriados y dias habiles: se marcan a mano en `DimCalendar`, una columna por zona (1 = feriado; el domingo se marca solo):
  `UPDATE dbo.DimCalendar SET FlHolidayChiclayo = 1, FlHolidayJaen = 1, FlHolidayPiura = 1 WHERE [Date] = '20270101';` y
  despues `EXEC dbo.sp_Update_DimDates @Forzar = 1;` (o esperar al siguiente job). `DimDates` lleva el calculo general (feriado
  solo si lo es en las tres zonas) y `cube.DimCalendar`, el de cada zona: una fila por dia y territorio, que se relaciona
  con `DimDates` (`DateKey`) y `DimTerritories` (`IdTerritory`). Una sede nueva necesita su columna en `DimCalendar` y su
  caso en esa vista; mientras tanto usa el calculo general.
- Vistas del cubo tabular: esquema `cube` (`cube/Views/<Tabla>.sql`), una por dimension y por hecho, con el
  nombre de su tabla, columnas en ingles y solo las que usa el modelo (sin fechas de carga, logins ni correos).
  Los nombres en espanol los pone el modelo. El cubo (`SSAS PRETORIA`) lo arma el usuario; Claude no lo toca.
  Almacenes: `DimWarehouses.IsMain` = 'Y' marca el principal de cada sede (el de `DimBranches.IdWarehouse`;
  lo llena `sp_Update_DimBranches`). El modelo solo ve los principales, tambien en las vistas de stock;
  las tablas guardan todos.
  El giro (`DimBusinessType`) no tiene vista: va dentro de `cube.DimCustomers`, y las vistas de hechos no llevan
  `IdBusinessType` (las tablas si, como en Roma).
  El ubigeo (`DimUbigeos`) tampoco tiene vista: va dentro de `cube.DimCustomers` (departamento > provincia >
  distrito, el de la direccion del cliente), y las vistas de hechos no llevan `IdUbigeo` (las tablas si).
  El equipo (`DimTeamGroups`) tampoco tiene vista: va dentro de `cube.DimTeams` (jerarquia equipo > mesa), y las
  vistas de hechos no llevan `IdTeamGroup` (las tablas si).
  La unidad (`DimUnits`) tampoco tiene vista: va dentro de `cube.DimProducts` (unidad de venta y minima). Las
  vistas de hechos no llevan `IdUnit` ni `Pieces`. Ventas y pedidos muestran `UnitMaxQuantity` (cajas o paquetes) y
  `UnitMinQuantity` (piezas); el stock, `UnitMax*` y `UnitMin*`. `Fact_Orders` las guarda asi; `Fact_Sales` guarda
  `UnitQuantity` (cantidad vendida) y `Quantity` (piezas), y su vista divide las piezas entre las del producto.
  La fuerza de ventas (`cube.DimSalesForce`) sale de la foto mensual `DimHistoryPortfolios`: una fila por cartera
  y mes con jefe, supervisor, vendedor de la cartera en ese mes y cartera (codigos y nombres), y `DateKey` = primer
  dia del mes. Los hechos del cubo llevan `IdSalesForce` (mes + cartera) en lugar de `IdPortfolio`, `IdSeller`,
  `IdSupervisor` e `IdSalesHead`; no hay vistas de jefes, supervisores, vendedores ni carteras. La venta va al
  vendedor de la cartera en el mes, no al que tomo el pedido (las tablas guardan los dos). El estado que muestra
  es el del vendedor en ese mes (`SellerIsActive`, guardado en la foto): con 'I' la cartera tiene un vendedor dado
  de baja en Goal, que la cartera conserva hasta que Goal la reasigne.

## Jobs de SQL Agent de Pretoria

Los scripts estan en `Datamart_Pretoria/Jobs/` (no se compilan). Volver a crear un job borra su historial.

| Job | Horario | Que hace |
|---|---|---|
| `DW_PRT Tables Daily` | cada 30 min, 06:10 a 21:40 | `dw.sp_Update_Stock`; `dw.sp_Update_Orders` mes anterior y actual |
| `PRETORIA Fact Orders & Stock` | cada 30 min, 06:15 a 21:45 | `sp_Update_AllDimensions`; `sp_Update_Fact_Orders`; `sp_Update_Fact_Stock` |
| `DW_PRT Tables Monthly` | 02:30 y 15:30 | `dw.sp_Update_Sales` mes anterior y actual |
| `PRETORIA Fact Sales` | 23:45 y 04:45 | `sp_Update_AllDimensions`; `sp_Update_Fact_Sales` |

El horario de Airbyte lo maneja el usuario; la ultima carga de cada tabla de Goal se ve en el bloque 7 de
`tools/Check-Dimensions.sql`. No hay avisos por correo cuando un job falla (RBI no tiene Database Mail).
Los jobs de Roma (`DW_SR3 Tables ...`, `ROMA Fact ...`) y de Valeca no se tocan.

## tools

- `Build-Project.ps1 [-Projects ...]`: compila en una copia fuera de OneDrive.
- `Compare-Project.ps1 [-Projects ...] [-Server RBI] [-Credential ...]`: compara proyecto contra servidor; solo lee.
  Compara columnas de tablas (y su orden) y el texto de SP, triggers, funciones y vistas; no compara indices ni restricciones.
- `Compare-Extractor.ps1 -Schema prt_<proveedor> -Reference <Proveedor> [-Connection ...]`: compara, en Extractors
  (192.168.2.53, credencial por defecto), las tablas de Pretoria con las de Roma: tablas, columnas, fila de titulos y
  formato de numeros y fechas (los codigos `COD_*` no). Solo lee; sale 0 si todo esta igual.
- `Export-Extractor.ps1 -Schema prt_<proveedor> [-Zones ...] [-OutputPath ...]`: escribe los archivos de un extractor de
  Pretoria como los de Roma (nombres, UTF-8 sin BOM, `;`, CRLF, titulos primero), un juego por zona de venta: la venta de
  la zona, el stock y las compras del almacen de su sede, y los maestros completos. Van a
  `Documentos\Extractores\<PROVEEDOR>\<yyyymmdd>\<sede>` (`ALICORP`, `ROMEX`; la sede por su nombre, p. ej. `CHICLAYO PROVINCIAS`, no
  su codigo). Solo lee; sirve mientras no exista el paquete SSIS de Pretoria.
- `Check-Dimensions.sql`: diagnostico de las dimensiones en SSMS (llaves, huerfanos, fila 0, fechas, NULL en el cubo,
  calendario, Goal contra las dimensiones, indices, opciones de las bases y pasos con error). Solo lee.
- `Check-Goal.sql`: datos maestros de Goal por corregir (clientes, productos, direcciones, carteras, promociones) y pedidos
  por revisar (abiertos hace mas de 3 dias, productos que nunca traen costo, costos fuera de escala), con la lista codigo
  por codigo. Solo lee; se repite despues de corregir en Goal.
- `RbiTools.psm1`: `New-RbiConnection`, `Connect-Rbi` (con `-Server` y `-Credential` para otro servidor), `Invoke-Sql`, `Get-SqlValue`, `Get-SqlTable`, `Show-Query`, `Invoke-SqlFile`,
  `Undo-OpenTransaction`, `Get-PretoriaJobs`, `Get-RunningJobCount`, `Wait-JobWindow`, `Start-JobAndWait`.
  El ejemplo de uso esta al inicio del archivo.

Los scripts de un despliegue puntual van al scratchpad, no al repositorio; solo lo reutilizable vive en `tools`.
