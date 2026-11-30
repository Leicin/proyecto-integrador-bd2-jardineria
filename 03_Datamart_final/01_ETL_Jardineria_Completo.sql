/* ============================================================================
   ETAPA 1: PREPARACIÓN DE BASES DE DATOS (STAGING Y DATA MART)
   ============================================================================ */
USE master;
GO


IF DB_ID('jardineria_staging') IS NOT NULL
BEGIN
    ALTER DATABASE jardineria_staging SET SINGLE_USER WITH ROLLBACK IMMEDIATE;
    DROP DATABASE jardineria_staging;
END
GO
CREATE DATABASE jardineria_staging;
GO

IF DB_ID('jardineria_dm') IS NOT NULL
BEGIN
    ALTER DATABASE jardineria_dm SET SINGLE_USER WITH ROLLBACK IMMEDIATE;
    DROP DATABASE jardineria_dm;
END
GO
CREATE DATABASE jardineria_dm;
GO

/* ============================================================================
   CREACIÓN DE TABLAS EN STAGING (Espejo limpio con metadatos de auditoría)
   ============================================================================ */
USE jardineria_staging;
GO

CREATE TABLE stg_oficina (
    ID_oficina INT,
    Descripcion VARCHAR(20),
    ciudad VARCHAR(50),
    pais VARCHAR(50),
    region VARCHAR(50),
    codigo_postal VARCHAR(20),
    telefono VARCHAR(30),
    linea_direccion1 VARCHAR(100),
    linea_direccion2 VARCHAR(100),
    fecha_extraccion DATETIME2 DEFAULT SYSDATETIME()
);

CREATE TABLE stg_empleado (
    ID_empleado INT,
    nombre VARCHAR(80),
    apellido1 VARCHAR(80),
    apellido2 VARCHAR(80),
    extension VARCHAR(20),
    email VARCHAR(120),
    ID_oficina INT,
    ID_jefe INT,
    puesto VARCHAR(80),
    fecha_extraccion DATETIME2 DEFAULT SYSDATETIME()
);

CREATE TABLE stg_categoria_producto (
    Id_Categoria INT,
    Desc_Categoria VARCHAR(80),
    descripcion_texto VARCHAR(MAX),
    fecha_extraccion DATETIME2 DEFAULT SYSDATETIME()
);

CREATE TABLE stg_cliente (
    ID_cliente INT,
    nombre_cliente VARCHAR(80),
    nombre_contacto VARCHAR(50),
    apellido_contacto VARCHAR(50),
    telefono VARCHAR(30),
    fax VARCHAR(30),
    linea_direccion1 VARCHAR(100),
    linea_direccion2 VARCHAR(100),
    ciudad VARCHAR(80),
    region VARCHAR(80),
    pais VARCHAR(80),
    codigo_postal VARCHAR(20),
    ID_empleado_rep_ventas INT,
    limite_credito NUMERIC(15,2),
    fecha_extraccion DATETIME2 DEFAULT SYSDATETIME()
);

CREATE TABLE stg_producto (
    ID_producto INT,
    CodigoProducto VARCHAR(30),
    nombre VARCHAR(100),
    Categoria INT,
    dimensiones VARCHAR(50),
    proveedor VARCHAR(80),
    descripcion VARCHAR(MAX),
    cantidad_en_stock INT,
    precio_venta NUMERIC(15,2),
    precio_proveedor NUMERIC(15,2),
    fecha_extraccion DATETIME2 DEFAULT SYSDATETIME()
);

CREATE TABLE stg_pedido (
    ID_pedido INT,
    fecha_pedido DATE,
    fecha_esperada DATE,
    fecha_entrega DATE,
    estado VARCHAR(30),
    comentarios VARCHAR(MAX),
    ID_cliente INT,
    fecha_extraccion DATETIME2 DEFAULT SYSDATETIME()
);

CREATE TABLE stg_detalle_pedido (
    ID_detalle_pedido INT,
    ID_pedido INT,
    ID_producto INT,
    cantidad INT,
    precio_unidad NUMERIC(15,2),
    numero_linea INT,
    fecha_extraccion DATETIME2 DEFAULT SYSDATETIME()
);
GO

/* ============================================================================
   CREACIÓN DEL MODELO ESTRELLA EN DATA MART (jardineria_dm)
   ============================================================================ */
USE jardineria_dm;
GO

CREATE TABLE Dim_Tiempo (
    SK_Tiempo INT PRIMARY KEY,        
    Fecha DATE NOT NULL UNIQUE,
    Anio INT NOT NULL,
    Trimestre TINYINT NOT NULL,
    Mes TINYINT NOT NULL,
    Nombre_Mes VARCHAR(20) NOT NULL,
    Dia TINYINT NOT NULL,
    Dia_Semana VARCHAR(20) NOT NULL,
    Es_Fin_Semana BIT NOT NULL
);

CREATE TABLE Dim_Oficina (
    SK_Oficina INT IDENTITY(1,1) PRIMARY KEY,
    ID_Oficina_NK INT NOT NULL UNIQUE,
    Codigo_Oficina VARCHAR(20) NOT NULL,
    Ciudad VARCHAR(50) NOT NULL,
    Pais VARCHAR(50) NOT NULL,
    Region VARCHAR(50) NOT NULL,
    Codigo_Postal VARCHAR(20) NOT NULL
);

CREATE TABLE Dim_Empleado (
    SK_Empleado INT IDENTITY(1,1) PRIMARY KEY,
    ID_Empleado_NK INT NOT NULL UNIQUE,
    Nombre_Completo VARCHAR(160) NOT NULL,
    Puesto VARCHAR(80) NOT NULL,
    Email VARCHAR(120) NOT NULL,
    ID_Jefe_NK INT NULL
);

CREATE TABLE Dim_Cliente (
    SK_Cliente INT IDENTITY(1,1) PRIMARY KEY,
    ID_Cliente_NK INT NOT NULL UNIQUE,
    Nombre_Cliente VARCHAR(80) NOT NULL,
    Contacto_Completo VARCHAR(100) NOT NULL,
    Ciudad VARCHAR(80) NOT NULL,
    Region VARCHAR(80) NOT NULL,
    Pais VARCHAR(80) NOT NULL,
    Limite_Credito NUMERIC(15,2) NOT NULL
);

CREATE TABLE Dim_Producto (
    SK_Producto INT IDENTITY(1,1) PRIMARY KEY,
    ID_Producto_NK INT NOT NULL UNIQUE,
    Codigo_Producto VARCHAR(30) NOT NULL,
    Nombre_Producto VARCHAR(100) NOT NULL,
    Categoria VARCHAR(80) NOT NULL,
    Proveedor VARCHAR(80) NOT NULL,
    Dimensiones VARCHAR(50) NOT NULL,
    Precio_Venta_Catalogo NUMERIC(15,2) NOT NULL,
    Precio_Proveedor NUMERIC(15,2) NOT NULL
);

CREATE TABLE Fact_Ventas_Pedido (
    SK_Venta INT IDENTITY(1,1) PRIMARY KEY,
    ID_Detalle_Pedido_NK INT NOT NULL,
    ID_Pedido_NK INT NOT NULL,
    Numero_Linea INT NOT NULL,
    SK_Tiempo_Pedido INT NOT NULL REFERENCES Dim_Tiempo(SK_Tiempo),
    SK_Tiempo_Entrega INT NOT NULL REFERENCES Dim_Tiempo(SK_Tiempo),
    SK_Cliente INT NOT NULL REFERENCES Dim_Cliente(SK_Cliente),
    SK_Producto INT NOT NULL REFERENCES Dim_Producto(SK_Producto),
    SK_Empleado INT NOT NULL REFERENCES Dim_Empleado(SK_Empleado),
    SK_Oficina INT NOT NULL REFERENCES Dim_Oficina(SK_Oficina),
    Estado_Pedido VARCHAR(30) NOT NULL,
    Cantidad INT NOT NULL,
    Precio_Unidad NUMERIC(15,2) NOT NULL,
    Subtotal_Linea NUMERIC(15,2) NOT NULL,
    Costo_Proveedor_Linea NUMERIC(15,2) NOT NULL,
    Margen_Bruto_Linea NUMERIC(15,2) NOT NULL,
    Dias_Diferencia_Entrega INT NULL
);
GO