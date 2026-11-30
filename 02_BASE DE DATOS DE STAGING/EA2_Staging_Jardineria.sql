

-- 1. CREACIÓN DE LA BASE DE DATOS DE STAGING LEICIN PEREA
DROP DATABASE IF EXISTS jardineria_staging;
GO
CREATE DATABASE jardineria_staging;
GO
USE jardineria_staging;
GO



-- Tabla 1: stg_oficina (Origen: jardineria.dbo.oficina)
CREATE TABLE stg_oficina (
    ID_oficina INT NOT NULL,
    Descripcion VARCHAR(10) NOT NULL,
    ciudad VARCHAR(30) NOT NULL,
    pais VARCHAR(50) NOT NULL,
    region VARCHAR(50) NULL,
    codigo_postal VARCHAR(10) NOT NULL,
    telefono VARCHAR(20) NOT NULL,
    linea_direccion1 VARCHAR(50) NOT NULL,
    linea_direccion2 VARCHAR(50) NULL,
    fecha_carga DATETIME NOT NULL DEFAULT GETDATE(),
    origen_sistema VARCHAR(30) NOT NULL DEFAULT 'jardineria_oltp'
);
GO

-- Tabla 2: stg_empleado (Origen: jardineria.dbo.empleado)
CREATE TABLE stg_empleado (
    ID_empleado INT NOT NULL,
    nombre VARCHAR(50) NOT NULL,
    apellido1 VARCHAR(50) NOT NULL,
    apellido2 VARCHAR(50) NULL,
    extension VARCHAR(10) NOT NULL,
    email VARCHAR(100) NOT NULL,
    ID_oficina INT NOT NULL,
    ID_jefe INT NULL,
    puesto VARCHAR(50) NULL,
    fecha_carga DATETIME NOT NULL DEFAULT GETDATE(),
    origen_sistema VARCHAR(30) NOT NULL DEFAULT 'jardineria_oltp'
);
GO

-- Tabla 3: stg_Categoria_producto (Origen: jardineria.dbo.Categoria_producto)
CREATE TABLE stg_Categoria_producto (
    Id_Categoria INT NOT NULL,
    Desc_Categoria VARCHAR(50) NOT NULL,
    descripcion_texto VARCHAR(MAX) NULL,
    descripcion_html VARCHAR(MAX) NULL,
    imagen VARCHAR(256) NULL,
    fecha_carga DATETIME NOT NULL DEFAULT GETDATE(),
    origen_sistema VARCHAR(30) NOT NULL DEFAULT 'jardineria_oltp'
);
GO

-- Tabla 4: stg_cliente (Origen: jardineria.dbo.cliente)
CREATE TABLE stg_cliente (
    ID_cliente INT NOT NULL,
    nombre_cliente VARCHAR(50) NOT NULL,
    nombre_contacto VARCHAR(30) NULL,
    apellido_contacto VARCHAR(30) NULL,
    telefono VARCHAR(15) NOT NULL,
    fax VARCHAR(15) NOT NULL,
    linea_direccion1 VARCHAR(50) NOT NULL,
    linea_direccion2 VARCHAR(50) NULL,
    ciudad VARCHAR(50) NOT NULL,
    region VARCHAR(50) NULL,
    pais VARCHAR(50) NULL,
    codigo_postal VARCHAR(10) NULL,
    ID_empleado_rep_ventas INT NULL,
    limite_credito NUMERIC(15,2) NULL,
    fecha_carga DATETIME NOT NULL DEFAULT GETDATE(),
    origen_sistema VARCHAR(30) NOT NULL DEFAULT 'jardineria_oltp'
);
GO

-- Tabla 5: stg_pedido (Origen: jardineria.dbo.pedido)
CREATE TABLE stg_pedido (
    ID_pedido INT NOT NULL,
    fecha_pedido DATE NOT NULL,
    fecha_esperada DATE NOT NULL,
    fecha_entrega DATE NULL,
    estado VARCHAR(15) NOT NULL,
    comentarios VARCHAR(MAX) NULL,
    ID_cliente INT NOT NULL,
    fecha_carga DATETIME NOT NULL DEFAULT GETDATE(),
    origen_sistema VARCHAR(30) NOT NULL DEFAULT 'jardineria_oltp'
);
GO

-- Tabla 6: stg_producto (Origen: jardineria.dbo.producto)
CREATE TABLE stg_producto (
    ID_producto VARCHAR(15) NOT NULL,
    nombre VARCHAR(70) NOT NULL,
    Categoria INT NOT NULL,
    dimensiones VARCHAR(25) NULL,
    proveedor VARCHAR(50) NULL,
    descripcion VARCHAR(MAX) NULL,
    cantidad_en_stock SMALLINT NOT NULL,
    precio_venta NUMERIC(15,2) NOT NULL,
    precio_proveedor NUMERIC(15,2) NULL,
    fecha_carga DATETIME NOT NULL DEFAULT GETDATE(),
    origen_sistema VARCHAR(30) NOT NULL DEFAULT 'jardineria_oltp'
);
GO

-- Tabla 7: stg_detalle_pedido (Origen: jardineria.dbo.detalle_pedido)
CREATE TABLE stg_detalle_pedido (
    ID_pedido INT NOT NULL,
    ID_producto VARCHAR(15) NOT NULL,
    cantidad INT NOT NULL,
    precio_unidad NUMERIC(15,2) NOT NULL,
    numero_linea SMALLINT NOT NULL,
    fecha_carga DATETIME NOT NULL DEFAULT GETDATE(),
    origen_sistema VARCHAR(30) NOT NULL DEFAULT 'jardineria_oltp'
);
GO

-- Tabla 8: stg_pago (Origen: jardineria.dbo.pago)
CREATE TABLE stg_pago (
    ID_cliente INT NOT NULL,
    forma_pago VARCHAR(40) NOT NULL,
    id_transaccion VARCHAR(50) NOT NULL,
    fecha_pago DATE NOT NULL,
    total NUMERIC(15,2) NOT NULL,
    fecha_carga DATETIME NOT NULL DEFAULT GETDATE(),
    origen_sistema VARCHAR(30) NOT NULL DEFAULT 'jardineria_oltp'
);
GO

-- ============================================================================
-- 3. EXTRACCIÓN DE DATOS DESDE JARDINERIA HACIA JARDINERIA_STAGING
-- ============================================================================

INSERT INTO stg_oficina (
    ID_oficina, Descripcion, ciudad, pais, region, codigo_postal,
    telefono, linea_direccion1, linea_direccion2
)
SELECT
    ID_oficina, Descripcion, ciudad, pais, region, codigo_postal,
    telefono, linea_direccion1, linea_direccion2
FROM jardineria.dbo.oficina;

INSERT INTO stg_empleado (
    ID_empleado, nombre, apellido1, apellido2, extension,
    email, ID_oficina, ID_jefe, puesto
)
SELECT
    ID_empleado, nombre, apellido1, apellido2, extension,
    email, ID_oficina, ID_jefe, puesto
FROM jardineria.dbo.empleado;

INSERT INTO stg_Categoria_producto (
    Id_Categoria, Desc_Categoria, descripcion_texto, descripcion_html, imagen
)
SELECT
    Id_Categoria, Desc_Categoria,
    CAST(descripcion_texto AS VARCHAR(MAX)),
    CAST(descripcion_html AS VARCHAR(MAX)),
    imagen
FROM jardineria.dbo.Categoria_producto;

INSERT INTO stg_cliente (
    ID_cliente, nombre_cliente, nombre_contacto, apellido_contacto,
    telefono, fax, linea_direccion1, linea_direccion2, ciudad,
    region, pais, codigo_postal, ID_empleado_rep_ventas, limite_credito
)
SELECT
    ID_cliente, nombre_cliente, nombre_contacto, apellido_contacto,
    telefono, fax, linea_direccion1, linea_direccion2, ciudad,
    region, pais, codigo_postal, ID_empleado_rep_ventas, limite_credito
FROM jardineria.dbo.cliente;

INSERT INTO stg_pedido (
    ID_pedido, fecha_pedido, fecha_esperada, fecha_entrega,
    estado, comentarios, ID_cliente
)
SELECT
    ID_pedido, fecha_pedido, fecha_esperada, fecha_entrega,
    estado, CAST(comentarios AS VARCHAR(MAX)), ID_cliente
FROM jardineria.dbo.pedido;

INSERT INTO stg_producto (
    ID_producto, nombre, Categoria, dimensiones, proveedor,
    descripcion, cantidad_en_stock, precio_venta, precio_proveedor
)
SELECT
    ID_producto, nombre, Categoria, dimensiones, proveedor,
    CAST(descripcion AS VARCHAR(MAX)),
    cantidad_en_stock, precio_venta, precio_proveedor
FROM jardineria.dbo.producto;

INSERT INTO stg_detalle_pedido (
    ID_pedido, ID_producto, cantidad, precio_unidad, numero_linea
)
SELECT
    ID_pedido, ID_producto, cantidad, precio_unidad, numero_linea
FROM jardineria.dbo.detalle_pedido;

INSERT INTO stg_pago (
    ID_cliente, forma_pago, id_transaccion, fecha_pago, total
)
SELECT
    ID_cliente, forma_pago, id_transaccion, fecha_pago, total
FROM jardineria.dbo.pago;
GO

-- ============================================================================
-- 4. AUDITORÍA Y CONTEO COMPARATIVO DE REGISTROS (ORIGEN VS STAGING)
-- ============================================================================

SELECT
    'oficina' AS Tabla,
    (SELECT COUNT(*) FROM jardineria.dbo.oficina) AS Registros_Origen,
    (SELECT COUNT(*) FROM jardineria_staging.dbo.stg_oficina) AS Registros_Staging,
    CASE WHEN (SELECT COUNT(*) FROM jardineria.dbo.oficina) = (SELECT COUNT(*) FROM jardineria_staging.dbo.stg_oficina) THEN 'OK' ELSE 'DIFERENCIA' END AS Estado_Validacion
UNION ALL
SELECT
    'empleado',
    (SELECT COUNT(*) FROM jardineria.dbo.empleado),
    (SELECT COUNT(*) FROM jardineria_staging.dbo.stg_empleado),
    CASE WHEN (SELECT COUNT(*) FROM jardineria.dbo.empleado) = (SELECT COUNT(*) FROM jardineria_staging.dbo.stg_empleado) THEN 'OK' ELSE 'DIFERENCIA' END
UNION ALL
SELECT
    'Categoria_producto',
    (SELECT COUNT(*) FROM jardineria.dbo.Categoria_producto),
    (SELECT COUNT(*) FROM jardineria_staging.dbo.stg_Categoria_producto),
    CASE WHEN (SELECT COUNT(*) FROM jardineria.dbo.Categoria_producto) = (SELECT COUNT(*) FROM jardineria_staging.dbo.stg_Categoria_producto) THEN 'OK' ELSE 'DIFERENCIA' END
UNION ALL
SELECT
    'cliente',
    (SELECT COUNT(*) FROM jardineria.dbo.cliente),
    (SELECT COUNT(*) FROM jardineria_staging.dbo.stg_cliente),
    CASE WHEN (SELECT COUNT(*) FROM jardineria.dbo.cliente) = (SELECT COUNT(*) FROM jardineria_staging.dbo.stg_cliente) THEN 'OK' ELSE 'DIFERENCIA' END
UNION ALL
SELECT
    'pedido',
    (SELECT COUNT(*) FROM jardineria.dbo.pedido),
    (SELECT COUNT(*) FROM jardineria_staging.dbo.stg_pedido),
    CASE WHEN (SELECT COUNT(*) FROM jardineria.dbo.pedido) = (SELECT COUNT(*) FROM jardineria_staging.dbo.stg_pedido) THEN 'OK' ELSE 'DIFERENCIA' END
UNION ALL
SELECT
    'producto',
    (SELECT COUNT(*) FROM jardineria.dbo.producto),
    (SELECT COUNT(*) FROM jardineria_staging.dbo.stg_producto),
    CASE WHEN (SELECT COUNT(*) FROM jardineria.dbo.producto) = (SELECT COUNT(*) FROM jardineria_staging.dbo.stg_producto) THEN 'OK' ELSE 'DIFERENCIA' END
UNION ALL
SELECT
    'detalle_pedido',
    (SELECT COUNT(*) FROM jardineria.dbo.detalle_pedido),
    (SELECT COUNT(*) FROM jardineria_staging.dbo.stg_detalle_pedido),
    CASE WHEN (SELECT COUNT(*) FROM jardineria.dbo.detalle_pedido) = (SELECT COUNT(*) FROM jardineria_staging.dbo.stg_detalle_pedido) THEN 'OK' ELSE 'DIFERENCIA' END
UNION ALL
SELECT
    'pago',
    (SELECT COUNT(*) FROM jardineria.dbo.pago),
    (SELECT COUNT(*) FROM jardineria_staging.dbo.stg_pago),
    CASE WHEN (SELECT COUNT(*) FROM jardineria.dbo.pago) = (SELECT COUNT(*) FROM jardineria_staging.dbo.stg_pago) THEN 'OK' ELSE 'DIFERENCIA' END;
GO

-- ============================================================================
-- 5. CONSULTAS DE PERFILADO / ANÁLISIS DE CALIDAD DE DATOS EN STAGING
-- ============================================================================

-- Verificación de clientes duplicados en origen (Lasas S.A.)
SELECT nombre_cliente, ciudad, telefono, COUNT(*) AS repeticiones
FROM stg_cliente
GROUP BY nombre_cliente, ciudad, telefono
HAVING COUNT(*) > 1;

-- Verificación de estados de pedido y fechas de entrega nulas
SELECT estado, COUNT(*) AS total_pedidos, SUM(CASE WHEN fecha_entrega IS NULL THEN 1 ELSE 0 END) AS sin_fecha_entrega
FROM stg_pedido
GROUP BY estado;

-- Muestra de registros cargados con marca de auditoría fecha_carga
SELECT TOP 5 ID_pedido, fecha_pedido, estado, ID_cliente, fecha_carga, origen_sistema
FROM stg_pedido;
GO
