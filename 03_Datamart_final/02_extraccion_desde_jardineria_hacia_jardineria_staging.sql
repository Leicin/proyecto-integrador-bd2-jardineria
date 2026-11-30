/* ============================================================================
   ETAPA 2: EXTRACCIÓN DESDE [jardineria] HACIA [jardineria_staging]
   ============================================================================ */
USE jardineria_staging;


TRUNCATE TABLE stg_oficina;
TRUNCATE TABLE stg_empleado;
TRUNCATE TABLE stg_categoria_producto;
TRUNCATE TABLE stg_cliente;
TRUNCATE TABLE stg_producto;
TRUNCATE TABLE stg_pedido;
TRUNCATE TABLE stg_detalle_pedido;

INSERT INTO stg_oficina (ID_oficina, Descripcion, ciudad, pais, region, codigo_postal, telefono, linea_direccion1, linea_direccion2)
SELECT ID_oficina, Descripcion, ciudad, pais, region, codigo_postal, telefono, linea_direccion1, linea_direccion2
FROM jardineria.dbo.oficina;

INSERT INTO stg_empleado (ID_empleado, nombre, apellido1, apellido2, extension, email, ID_oficina, ID_jefe, puesto)
SELECT ID_empleado, nombre, apellido1, apellido2, extension, email, ID_oficina, ID_jefe, puesto
FROM jardineria.dbo.empleado;

INSERT INTO stg_categoria_producto (Id_Categoria, Desc_Categoria, descripcion_texto)
SELECT Id_Categoria, Desc_Categoria, CAST(descripcion_texto AS VARCHAR(MAX))
FROM jardineria.dbo.Categoria_producto;

INSERT INTO stg_cliente (ID_cliente, nombre_cliente, nombre_contacto, apellido_contacto, telefono, fax, linea_direccion1, linea_direccion2, ciudad, region, pais, codigo_postal, ID_empleado_rep_ventas, limite_credito)
SELECT ID_cliente, nombre_cliente, nombre_contacto, apellido_contacto, telefono, fax, linea_direccion1, linea_direccion2, ciudad, region, pais, codigo_postal, ID_empleado_rep_ventas, limite_credito
FROM jardineria.dbo.cliente;

INSERT INTO stg_producto (ID_producto, CodigoProducto, nombre, Categoria, dimensiones, proveedor, descripcion, cantidad_en_stock, precio_venta, precio_proveedor)
SELECT ID_producto, CodigoProducto, nombre, Categoria, dimensiones, proveedor, CAST(descripcion AS VARCHAR(MAX)), cantidad_en_stock, precio_venta, precio_proveedor
FROM jardineria.dbo.producto;

INSERT INTO stg_pedido (ID_pedido, fecha_pedido, fecha_esperada, fecha_entrega, estado, comentarios, ID_cliente)
SELECT ID_pedido, fecha_pedido, fecha_esperada, fecha_entrega, estado, CAST(comentarios AS VARCHAR(MAX)), ID_cliente
FROM jardineria.dbo.pedido;

INSERT INTO stg_detalle_pedido (ID_detalle_pedido, ID_pedido, ID_producto, cantidad, precio_unidad, numero_linea)
SELECT ID_detalle_pedido, ID_pedido, ID_producto, cantidad, precio_unidad, numero_linea
FROM jardineria.dbo.detalle_pedido;
GO

/* ============================================================================
   VERIFICACIÓN DE INTEGRIDAD Y CONSISTENCIA EN STAGING
   ============================================================================ */
-- 1. Conteo comparativo Origen vs Staging
SELECT 'oficina' AS tabla, (SELECT COUNT(*) FROM jardineria.dbo.oficina) AS origen, (SELECT COUNT(*) FROM stg_oficina) AS staging
UNION ALL
SELECT 'empleado', (SELECT COUNT(*) FROM jardineria.dbo.empleado), (SELECT COUNT(*) FROM stg_empleado)
UNION ALL
SELECT 'cliente', (SELECT COUNT(*) FROM jardineria.dbo.cliente), (SELECT COUNT(*) FROM stg_cliente)
UNION ALL
SELECT 'producto', (SELECT COUNT(*) FROM jardineria.dbo.producto), (SELECT COUNT(*) FROM stg_producto)
UNION ALL
SELECT 'pedido', (SELECT COUNT(*) FROM jardineria.dbo.pedido), (SELECT COUNT(*) FROM stg_pedido)
UNION ALL
SELECT 'detalle_pedido', (SELECT COUNT(*) FROM jardineria.dbo.detalle_pedido), (SELECT COUNT(*) FROM stg_detalle_pedido);

-- 2. Detección de duplicados lógicos en detalle_pedido (mismo pedido, producto y línea)
SELECT ID_pedido, ID_producto, numero_linea, COUNT(*) AS repeticiones
FROM stg_detalle_pedido
GROUP BY ID_pedido, ID_producto, numero_linea
HAVING COUNT(*) > 1;

-- 3. Verificación de huérfanos en llaves foráneas
SELECT COUNT(*) AS detalles_sin_pedido
FROM stg_detalle_pedido d
LEFT JOIN stg_pedido p ON d.ID_pedido = p.ID_pedido
WHERE p.ID_pedido IS NULL;

SELECT COUNT(*) AS detalles_sin_producto
FROM stg_detalle_pedido d
LEFT JOIN stg_producto pr ON d.ID_producto = pr.ID_producto
WHERE pr.ID_producto IS NULL;
GO