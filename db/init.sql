CREATE DATABASE IF NOT EXISTS tienda_perritos;
USE tienda_perritos;

CREATE TABLE IF NOT EXISTS productos (
  id INT AUTO_INCREMENT PRIMARY KEY,
  nombre VARCHAR(150) NOT NULL,
  descripcion TEXT,
  precio DECIMAL(10,2) NOT NULL,
  stock INT NOT NULL DEFAULT 0,
  creado_en TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

-- Datos de ejemplo para poder probar el CRUD apenas levante
INSERT INTO productos (nombre, descripcion, precio, stock) VALUES
  ('Alimento Premium Cachorro', 'Sabor pollo, razas pequeñas', 19990, 25),
  ('Alimento Adulto Todas las Razas', 'Sabor carne, bolsa 15kg', 24990, 15),
  ('Snacks Dentales', 'Pack x10 unidades', 7990, 40);
