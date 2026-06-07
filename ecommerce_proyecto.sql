-- ============================================================
--  PROYECTO INTEGRADOR SQL
--  Empresa ficticia: TiendaMax S.A. (E-commerce Argentina)
--  Motor compatible: PostgreSQL 14+
--  Autor: Proyecto Integrador - Curso SQL
-- ============================================================


-- ============================================================
-- SECCIÓN 1: CREACIÓN DE ESQUEMAS
-- Los esquemas organizan las tablas por área de negocio,
-- evitando conflictos de nombres y mejorando la seguridad.
-- ============================================================

CREATE SCHEMA IF NOT EXISTS ventas;
    -- Área comercial: clientes, pedidos y transacciones.

CREATE SCHEMA IF NOT EXISTS logistica;
    -- Área operativa: envíos, destinos y seguimiento de entregas.

CREATE SCHEMA IF NOT EXISTS analytics;
    -- Área de inteligencia: reportes, métricas y análisis de negocio.


-- ============================================================
-- SECCIÓN 2: TABLAS DEL ESQUEMA "ventas"
-- ============================================================

-- Tabla: ventas.clientes
-- Almacena los datos de los clientes registrados en la plataforma.
-- Se usa VARCHAR(100) para nombres ya que es suficiente y eficiente.
-- email tiene restricción UNIQUE porque no pueden existir dos
-- cuentas con el mismo correo electrónico.
CREATE TABLE ventas.clientes (
    id_cliente      SERIAL          PRIMARY KEY,
    nombre          VARCHAR(100)    NOT NULL,
    email           VARCHAR(150)    NOT NULL UNIQUE,
    telefono        VARCHAR(20),
    fecha_registro  DATE            NOT NULL DEFAULT CURRENT_DATE,
    activo          BOOLEAN         NOT NULL DEFAULT TRUE
);

-- Tabla: ventas.productos
-- Catálogo de productos disponibles en la tienda.
-- precio usa NUMERIC(10,2) para exactitud monetaria (evita errores de FLOAT).
-- stock DEFAULT 0 asegura que nunca quede NULL por error de carga.
CREATE TABLE ventas.productos (
    id_producto     SERIAL          PRIMARY KEY,
    nombre          VARCHAR(200)    NOT NULL,
    categoria       VARCHAR(80),
    precio          NUMERIC(10,2)   NOT NULL CHECK (precio >= 0),
    stock           INT             NOT NULL DEFAULT 0 CHECK (stock >= 0),
    fecha_alta      DATE            NOT NULL DEFAULT CURRENT_DATE
);

-- Tabla: ventas.pedidos
-- Registra cada compra realizada por un cliente.
-- total usa NUMERIC(12,2) para soportar montos grandes en ARS.
-- estado limita los valores válidos mediante CHECK.
CREATE TABLE ventas.pedidos (
    id_pedido       SERIAL          PRIMARY KEY,
    id_cliente      INT             NOT NULL REFERENCES ventas.clientes(id_cliente),
    fecha_pedido    DATE            NOT NULL DEFAULT CURRENT_DATE,
    total           NUMERIC(12,2)   NOT NULL CHECK (total >= 0),
    estado          VARCHAR(20)     NOT NULL DEFAULT 'pendiente'
                                    CHECK (estado IN ('pendiente','confirmado','enviado','entregado','cancelado'))
);


-- ============================================================
-- SECCIÓN 3: TABLAS DEL ESQUEMA "logistica"
-- ============================================================

-- Tabla: logistica.envios
-- Registra el despacho físico de cada pedido aprobado.
-- La FK a ventas.pedidos vincula operaciones con ventas.
-- fecha_entrega_estimada es NULLABLE porque se calcula después.
CREATE TABLE logistica.envios (
    id_envio                INT         PRIMARY KEY GENERATED ALWAYS AS IDENTITY,
    id_pedido               INT         NOT NULL REFERENCES ventas.pedidos(id_pedido),
    destino                 VARCHAR(200) NOT NULL,
    fecha_envio             DATE        NOT NULL DEFAULT CURRENT_DATE,
    fecha_entrega_estimada  DATE,
    transportista           VARCHAR(100),
    estado_envio            VARCHAR(20) NOT NULL DEFAULT 'en_deposito'
                                        CHECK (estado_envio IN ('en_deposito','en_transito','entregado','devuelto'))
);

-- Tabla: logistica.almacenes
-- Registra los depósitos desde donde se despachan los productos.
CREATE TABLE logistica.almacenes (
    id_almacen      SERIAL      PRIMARY KEY,
    nombre          VARCHAR(100) NOT NULL,
    ciudad          VARCHAR(80)  NOT NULL,
    provincia       VARCHAR(80)  NOT NULL DEFAULT 'Buenos Aires',
    capacidad_m2    NUMERIC(8,2)
);


-- ============================================================
-- SECCIÓN 4: TABLAS DEL ESQUEMA "analytics"
-- ============================================================

-- Tabla: analytics.reportes
-- Centraliza los reportes generados por el área de inteligencia.
-- tipo_reporte permite filtrar y clasificar fácilmente los informes.
CREATE TABLE analytics.reportes (
    id_reporte      SERIAL          PRIMARY KEY,
    descripcion     VARCHAR(500)    NOT NULL,
    tipo_reporte    VARCHAR(50)     NOT NULL
                                    CHECK (tipo_reporte IN ('ventas','logistica','clientes','productos','financiero')),
    fecha_creacion  DATE            NOT NULL DEFAULT CURRENT_DATE,
    generado_por    VARCHAR(100)    NOT NULL DEFAULT 'sistema',
    url_archivo     TEXT
);

-- Tabla: analytics.metricas_diarias
-- Almacena KPIs (indicadores clave) calculados por día.
-- fecha tiene restricción UNIQUE para evitar duplicar el mismo día.
CREATE TABLE analytics.metricas_diarias (
    id_metrica          SERIAL          PRIMARY KEY,
    fecha               DATE            NOT NULL UNIQUE,
    total_pedidos       INT             NOT NULL DEFAULT 0,
    ingresos_totales    NUMERIC(14,2)   NOT NULL DEFAULT 0.00,
    nuevos_clientes     INT             NOT NULL DEFAULT 0,
    envios_realizados   INT             NOT NULL DEFAULT 0
);


-- ============================================================
-- SECCIÓN 5: ROLES Y PERMISOS
-- Principio de mínimo privilegio: cada rol solo accede
-- a lo que necesita para cumplir su función.
-- ============================================================

-- Rol para el equipo de ventas: lee y escribe en su esquema,
-- solo lectura en analytics para consultar reportes.
CREATE ROLE rol_ventas;
GRANT USAGE ON SCHEMA ventas TO rol_ventas;
GRANT SELECT, INSERT, UPDATE ON ALL TABLES IN SCHEMA ventas TO rol_ventas;
GRANT USAGE ON SCHEMA analytics TO rol_ventas;
GRANT SELECT ON ALL TABLES IN SCHEMA analytics TO rol_ventas;

-- Rol para el equipo de logística: acceso completo a su esquema
-- y lectura de pedidos de ventas para coordinar despachos.
CREATE ROLE rol_logistica;
GRANT USAGE ON SCHEMA logistica TO rol_logistica;
GRANT SELECT, INSERT, UPDATE ON ALL TABLES IN SCHEMA logistica TO rol_logistica;
GRANT USAGE ON SCHEMA ventas TO rol_logistica;
GRANT SELECT ON ventas.pedidos TO rol_logistica;

-- Rol de analista: solo lectura en todos los esquemas.
-- No puede modificar datos, solo consultarlos.
CREATE ROLE rol_analytics;
GRANT USAGE ON SCHEMA ventas, logistica, analytics TO rol_analytics;
GRANT SELECT ON ALL TABLES IN SCHEMA ventas TO rol_analytics;
GRANT SELECT ON ALL TABLES IN SCHEMA logistica TO rol_analytics;
GRANT SELECT, INSERT, UPDATE ON ALL TABLES IN SCHEMA analytics TO rol_analytics;

-- Rol administrador: acceso total. Solo para DBAs.
CREATE ROLE rol_admin;
GRANT ALL PRIVILEGES ON SCHEMA ventas, logistica, analytics TO rol_admin;
GRANT ALL PRIVILEGES ON ALL TABLES IN SCHEMA ventas TO rol_admin;
GRANT ALL PRIVILEGES ON ALL TABLES IN SCHEMA logistica TO rol_admin;
GRANT ALL PRIVILEGES ON ALL TABLES IN SCHEMA analytics TO rol_admin;


-- ============================================================
-- SECCIÓN 6: DATOS DE EJEMPLO (INSERTS)
-- Datos de muestra para verificar que el esquema funciona.
-- ============================================================

INSERT INTO ventas.clientes (nombre, email, telefono) VALUES
    ('María González',  'maria.gonzalez@email.com',  '011-4523-7891'),
    ('Carlos Rodríguez','carlos.rodriguez@email.com', '351-4412-5566'),
    ('Laura Martínez',  'laura.martinez@email.com',   '261-4890-1234');

INSERT INTO ventas.productos (nombre, categoria, precio, stock) VALUES
    ('Auriculares Bluetooth Pro',   'Electrónica',  45990.00, 50),
    ('Mochila Urbana 30L',          'Accesorios',   18500.00, 120),
    ('Teclado Mecánico RGB',        'Electrónica',  67800.00, 30);

INSERT INTO ventas.pedidos (id_cliente, total, estado) VALUES
    (1, 45990.00, 'confirmado'),
    (2, 86300.00, 'enviado'),
    (3, 18500.00, 'pendiente');

INSERT INTO logistica.almacenes (nombre, ciudad, provincia) VALUES
    ('Depósito Central',    'Buenos Aires', 'Buenos Aires'),
    ('Depósito Córdoba',    'Córdoba',      'Córdoba');

INSERT INTO logistica.envios (id_pedido, destino, fecha_envio, fecha_entrega_estimada, transportista, estado_envio) VALUES
    (1, 'Av. Corrientes 1234, CABA',        CURRENT_DATE, CURRENT_DATE + 3, 'OCA',          'en_transito'),
    (2, 'Bv. San Juan 500, Córdoba',        CURRENT_DATE, CURRENT_DATE + 5, 'Andreani',     'en_transito');

INSERT INTO analytics.reportes (descripcion, tipo_reporte, generado_por) VALUES
    ('Resumen de ventas - semana 1 junio 2025',     'ventas',    'sistema'),
    ('Eficiencia de entregas - mayo 2025',          'logistica', 'sistema'),
    ('Nuevos clientes registrados - junio 2025',    'clientes',  'analista_01');

INSERT INTO analytics.metricas_diarias (fecha, total_pedidos, ingresos_totales, nuevos_clientes, envios_realizados) VALUES
    (CURRENT_DATE - 2, 15, 485000.00, 3, 12),
    (CURRENT_DATE - 1, 22, 720500.00, 5, 19),
    (CURRENT_DATE,      8, 210300.00, 1,  6);


-- ============================================================
-- FIN DEL SCRIPT
-- ============================================================
