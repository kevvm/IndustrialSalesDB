PRAGMA foreign_keys = ON;

-- 1. Tabla maestra de clientes industriales
CREATE TABLE IF NOT EXISTS clientes (
    cliente_id INTEGER PRIMARY KEY AUTOINCREMENT,
    nombre_empresa TEXT NOT NULL,
    segmento TEXT NOT NULL CHECK (segmento IN ('Manufactura', 'Alimentos y Bebidas', 'Textil', 'Logística')),
    ciudad TEXT NOT NULL,
    fecha_registro DATE NOT NULL CHECK (date(fecha_registro) IS fecha_registro)
);

-- 2. Tabla maestra de categorías de producto
CREATE TABLE IF NOT EXISTS categorias (
    categoria_id INTEGER PRIMARY KEY AUTOINCREMENT,
    nombre_categoria TEXT NOT NULL UNIQUE,
    descripcion TEXT
);

-- 3. Tabla maestra de productos técnicos
CREATE TABLE IF NOT EXISTS productos (
    producto_id INTEGER PRIMARY KEY AUTOINCREMENT,
    sku TEXT NOT NULL UNIQUE,
    nombre_producto TEXT NOT NULL,
    categoria_id INTEGER NOT NULL,
    costo_unitario REAL NOT NULL CHECK (costo_unitario > 0),
    precio_unitario REAL NOT NULL CHECK (precio_unitario >= costo_unitario),
    FOREIGN KEY (categoria_id) REFERENCES categorias(categoria_id)
);

-- 4. Tabla de cabecera de transacciones (ventas)
CREATE TABLE IF NOT EXISTS ventas (
    venta_id INTEGER PRIMARY KEY AUTOINCREMENT,
    cliente_id INTEGER NOT NULL,
    fecha_venta DATE NOT NULL CHECK (date(fecha_venta) IS fecha_venta),
    canal_venta TEXT NOT NULL CHECK (canal_venta IN ('Ejecutivo Cuenta', 'Portal B2B', 'Licitación')),
    estado TEXT NOT NULL DEFAULT 'Completada' CHECK (estado IN ('Completada', 'Pendiente', 'Cancelada')),
    FOREIGN KEY (cliente_id) REFERENCES clientes(cliente_id)
);

-- 5. Tabla de detalle (resuelve relación N:M entre ventas y productos)
CREATE TABLE IF NOT EXISTS detalle_ventas (
    detalle_id INTEGER PRIMARY KEY AUTOINCREMENT,
    venta_id INTEGER NOT NULL,
    producto_id INTEGER NOT NULL,
    cantidad INTEGER NOT NULL CHECK (cantidad > 0),
    precio_venta_aplicado REAL NOT NULL CHECK (precio_venta_aplicado > 0),
    descuento_pct REAL NOT NULL DEFAULT 0 CHECK (descuento_pct >= 0 AND descuento_pct <= 50),
    -- Un producto aparece una sola vez por orden (las cantidades se consolidan en la línea)
    UNIQUE (venta_id, producto_id),
    FOREIGN KEY (venta_id) REFERENCES ventas(venta_id) ON DELETE CASCADE,
    FOREIGN KEY (producto_id) REFERENCES productos(producto_id)
);

-- Índices para acelerar filtros y JOINs por fecha, estado, cliente y producto.
-- El JOIN ventas -> detalle_ventas usa venta_id: lo cubre el índice implícito
-- de la restricción UNIQUE (venta_id, producto_id), cuya primera columna es venta_id.
CREATE INDEX IF NOT EXISTS idx_ventas_fecha ON ventas(fecha_venta);
CREATE INDEX IF NOT EXISTS idx_ventas_estado_fecha ON ventas(estado, fecha_venta);
CREATE INDEX IF NOT EXISTS idx_ventas_cliente ON ventas(cliente_id);
CREATE INDEX IF NOT EXISTS idx_productos_categoria ON productos(categoria_id);
CREATE INDEX IF NOT EXISTS idx_detalle_producto ON detalle_ventas(producto_id);
