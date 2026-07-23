-- =========================================================
-- FinFlow - Base de Datos Transaccional
-- Práctica 15: Chaos Engineering & Disaster Recovery
-- =========================================================

CREATE TABLE IF NOT EXISTS finflow_transacciones (
    id              SERIAL PRIMARY KEY,
    cliente         VARCHAR(120)   NOT NULL,
    monto           NUMERIC(12,2)  NOT NULL,
    tipo            VARCHAR(30)    NOT NULL,
    estado          VARCHAR(20)    NOT NULL DEFAULT 'in_review',
    creado_en       TIMESTAMP      NOT NULL DEFAULT NOW()
);

-- Línea base: 15 registros transaccionales críticos
INSERT INTO finflow_transacciones (cliente, monto, tipo, estado) VALUES
('Juan Perez',        150.00, 'deposito',   'completado'),
('Maria Lopez',       320.50, 'retiro',     'completado'),
('Carlos Andrade',     89.90, 'transferencia','completado'),
('Ana Torres',        500.00, 'deposito',   'completado'),
('Luis Salazar',      210.00, 'retiro',     'completado'),
('Sofia Castro',       75.30, 'transferencia','completado'),
('Pedro Ramirez',     980.00, 'deposito',   'completado'),
('Lucia Vega',        140.25, 'retiro',     'completado'),
('Diego Morales',     600.00, 'transferencia','completado'),
('Valentina Cruz',     45.00, 'deposito',   'completado'),
('Andres Ortiz',      275.75, 'retiro',     'completado'),
('Camila Reyes',      920.10, 'transferencia','completado'),
('Fernando Paredes',  310.00, 'deposito',   'completado'),
('Gabriela Nunez',     60.00, 'retiro',     'completado'),
('Ricardo Suarez',    430.40, 'transferencia','completado');
