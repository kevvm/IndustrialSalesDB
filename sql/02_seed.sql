PRAGMA foreign_keys = ON;

-- 1. Categorías de suministros industriales
INSERT INTO categorias (nombre_categoria, descripcion) VALUES
('Automatización y Control', 'PLCs, sensores inductivos, variadores de frecuencia y relés'),
('Neumática', 'Cilindros, electroválvulas, racores y unidades de mantenimiento FRL'),
('Potencia Eléctrica', 'Motores trifásicos, contactores, guardamotores y cableado industrial'),
('Seguridad Industrial', 'Cortinas ópticas, paros de emergencia, bloqueos LOTO y EPP técnico');

-- 2. Catálogo de productos técnicos
INSERT INTO productos (sku, nombre_producto, categoria_id, costo_unitario, precio_unitario) VALUES
('AUT-101', 'Sensor Inductivo M18 PNP 24VDC', 1, 22.00, 38.50),
('AUT-102', 'Variador de Frecuencia 3HP 220V', 1, 210.00, 345.00),
('AUT-103', 'PLC Compacto 14 Entradas / 10 Salidas', 1, 310.00, 490.00),
('NEU-201', 'Electroválvula 5/2 Doble Solenoide 24V', 2, 34.00, 58.00),
('NEU-202', 'Cilindro Neumático ISO 15552 63x200mm', 2, 68.00, 115.00),
('ELE-301', 'Contactor Tripolar 32A Bobina 110VAC', 3, 28.00, 49.00),
('ELE-302', 'Motor Trifásico 5HP 1800RPM Alta Eficiencia', 3, 380.00, 595.00),
('SEG-401', 'Cortina Óptica de Seguridad 600mm Tipo 4', 4, 290.00, 460.00);

-- 3. Clientes industriales B2B
INSERT INTO clientes (nombre_empresa, segmento, ciudad, fecha_registro) VALUES
('Plásticos del Pacífico S.A.', 'Manufactura', 'San Juan Opico', '2025-03-15'),
('Embotelladora Central', 'Alimentos y Bebidas', 'Santa Tecla', '2025-05-10'),
('Textiles de Exportación Salvadoreños', 'Textil', 'Soyapango', '2025-06-22'),
('Operadora Logística del Istmo', 'Logística', 'Apopa', '2025-08-04'),
('Alimentos Procesados del Norte', 'Alimentos y Bebidas', 'Quezaltepeque', '2025-09-18'),
('Metalmecánica Industrial S.A.', 'Manufactura', 'Antiguo Cuscatlán', '2026-01-12');

-- 4. Órdenes de venta (Octubre, Noviembre y Diciembre 2026)
INSERT INTO ventas (cliente_id, fecha_venta, canal_venta, estado) VALUES
(1, '2026-10-04', 'Ejecutivo Cuenta', 'Completada'),
(2, '2026-10-12', 'Licitación', 'Completada'),
(3, '2026-10-19', 'Portal B2B', 'Completada'),
(4, '2026-10-27', 'Portal B2B', 'Completada'),
(1, '2026-11-03', 'Ejecutivo Cuenta', 'Completada'),
(5, '2026-11-09', 'Ejecutivo Cuenta', 'Completada'),
(2, '2026-11-15', 'Portal B2B', 'Completada'),
(6, '2026-11-21', 'Licitación', 'Completada'),
(3, '2026-11-26', 'Portal B2B', 'Cancelada'),
(1, '2026-12-01', 'Licitación', 'Completada'),
(2, '2026-12-02', 'Ejecutivo Cuenta', 'Completada'),
(4, '2026-12-04', 'Portal B2B', 'Completada'),
(6, '2026-12-05', 'Ejecutivo Cuenta', 'Completada'),
(5, '2026-12-06', 'Portal B2B', 'Completada');

-- 5. Detalle de líneas por orden (relación N:M)
INSERT INTO detalle_ventas (venta_id, producto_id, cantidad, precio_venta_aplicado, descuento_pct) VALUES
-- Octubre 2026
(1, 1, 15, 38.50, 5.0),
(1, 4, 8, 58.00, 0.0),
(2, 2, 4, 345.00, 8.0),
(2, 8, 2, 460.00, 5.0),
(3, 6, 12, 49.00, 0.0),
(4, 1, 10, 38.50, 0.0),
(4, 5, 4, 115.00, 0.0),
-- Noviembre 2026
(5, 3, 3, 490.00, 10.0),
(5, 1, 20, 38.50, 5.0),
(6, 7, 2, 595.00, 5.0),
(6, 6, 10, 49.00, 0.0),
(7, 4, 15, 58.00, 5.0),
(7, 5, 6, 115.00, 5.0),
(8, 8, 4, 460.00, 10.0),
(8, 2, 3, 345.00, 8.0),
(9, 7, 5, 595.00, 0.0), -- Orden cancelada (no debe sumar en reportes)
-- Diciembre 2026
(10, 3, 5, 490.00, 10.0),
(10, 8, 3, 460.00, 8.0),
(11, 2, 6, 345.00, 10.0),
(11, 1, 25, 38.50, 5.0),
(12, 5, 10, 115.00, 5.0),
(12, 4, 12, 58.00, 0.0),
(13, 7, 4, 595.00, 8.0),
(13, 6, 15, 49.00, 5.0),
(14, 2, 4, 345.00, 5.0),
(14, 3, 2, 490.00, 5.0);