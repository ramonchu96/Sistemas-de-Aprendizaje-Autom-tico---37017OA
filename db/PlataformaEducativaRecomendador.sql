-- =========================================================
-- BASE DE DATOS: PlataformaEducativaRecomendador
-- Sistema de recomendación de cursos
-- Script completo de creación + inserciones
-- Motor: SQL Server
-- =========================================================

IF DB_ID('PlataformaEducativaRecomendador') IS NULL
BEGIN
    CREATE DATABASE PlataformaEducativaRecomendador;
END
GO

USE PlataformaEducativaRecomendador;
GO

-- =========================================================
-- ELIMINAR OBJETOS SI EXISTEN
-- =========================================================

IF OBJECT_ID('dbo.vw_resumen_usuarios', 'V') IS NOT NULL DROP VIEW dbo.vw_resumen_usuarios;
GO

IF OBJECT_ID('dbo.recomendaciones_generadas', 'U') IS NOT NULL DROP TABLE dbo.recomendaciones_generadas;
IF OBJECT_ID('dbo.valoraciones_curso', 'U') IS NOT NULL DROP TABLE dbo.valoraciones_curso;
IF OBJECT_ID('dbo.sesiones_aprendizaje', 'U') IS NOT NULL DROP TABLE dbo.sesiones_aprendizaje;
IF OBJECT_ID('dbo.interacciones_usuario_curso', 'U') IS NOT NULL DROP TABLE dbo.interacciones_usuario_curso;
IF OBJECT_ID('dbo.clics_vistas_curso', 'U') IS NOT NULL DROP TABLE dbo.clics_vistas_curso;
IF OBJECT_ID('dbo.preferencias_usuario', 'U') IS NOT NULL DROP TABLE dbo.preferencias_usuario;
IF OBJECT_ID('dbo.cursos', 'U') IS NOT NULL DROP TABLE dbo.cursos;
IF OBJECT_ID('dbo.categorias', 'U') IS NOT NULL DROP TABLE dbo.categorias;
IF OBJECT_ID('dbo.usuarios', 'U') IS NOT NULL DROP TABLE dbo.usuarios;
GO

-- =========================================================
-- TABLA: usuarios
-- =========================================================

CREATE TABLE dbo.usuarios (
    id_usuario INT PRIMARY KEY,
    nombre VARCHAR(100) NOT NULL,
    email VARCHAR(150) NOT NULL UNIQUE,
    edad INT NULL,
    nivel_educativo VARCHAR(50) NULL,
    experiencia_previa VARCHAR(50) NULL,
    objetivo_aprendizaje VARCHAR(100) NULL,
    fecha_registro DATE NOT NULL,
    pais VARCHAR(50) NULL,
    activo BIT NOT NULL DEFAULT 1
);
GO

-- =========================================================
-- TABLA: categorias
-- =========================================================

CREATE TABLE dbo.categorias (
    id_categoria INT PRIMARY KEY,
    nombre VARCHAR(100) NOT NULL,
    descripcion VARCHAR(255) NULL
);
GO

-- =========================================================
-- TABLA: cursos
-- =========================================================

CREATE TABLE dbo.cursos (
    id_curso INT PRIMARY KEY,
    titulo VARCHAR(150) NOT NULL,
    descripcion VARCHAR(500) NULL,
    id_categoria INT NOT NULL,
    nivel VARCHAR(30) NULL,
    duracion_horas DECIMAL(5,2) NULL,
    idioma VARCHAR(30) NULL,
    fecha_publicacion DATE NULL,
    puntuacion_media DECIMAL(3,2) NOT NULL DEFAULT 0,
    total_valoraciones INT NOT NULL DEFAULT 0,
    activo BIT NOT NULL DEFAULT 1,
    CONSTRAINT FK_cursos_categorias FOREIGN KEY (id_categoria) REFERENCES dbo.categorias(id_categoria)
);
GO

-- =========================================================
-- TABLA: preferencias_usuario
-- =========================================================

CREATE TABLE dbo.preferencias_usuario (
    id_preferencia INT PRIMARY KEY,
    id_usuario INT NOT NULL,
    id_categoria INT NOT NULL,
    nivel_interes INT NOT NULL,
    CONSTRAINT CK_preferencias_usuario_nivel_interes CHECK (nivel_interes BETWEEN 1 AND 5),
    CONSTRAINT FK_preferencias_usuario_usuarios FOREIGN KEY (id_usuario) REFERENCES dbo.usuarios(id_usuario),
    CONSTRAINT FK_preferencias_usuario_categorias FOREIGN KEY (id_categoria) REFERENCES dbo.categorias(id_categoria)
);
GO

-- =========================================================
-- TABLA: clics_vistas_curso
-- Distingue entre vista, inicio, progreso y completado
-- =========================================================

CREATE TABLE dbo.clics_vistas_curso (
    id_evento INT PRIMARY KEY,
    id_usuario INT NOT NULL,
    id_curso INT NOT NULL,
    tipo_evento VARCHAR(20) NOT NULL,
    fecha_evento DATETIME NOT NULL,
    origen VARCHAR(30) NULL,
    dispositivo VARCHAR(30) NULL,
    duracion_segundos INT NOT NULL DEFAULT 0,
    CONSTRAINT CK_clics_vistas_curso_tipo_evento CHECK (tipo_evento IN ('vista', 'inicio', 'progreso', 'completado')),
    CONSTRAINT FK_clics_vistas_curso_usuarios FOREIGN KEY (id_usuario) REFERENCES dbo.usuarios(id_usuario),
    CONSTRAINT FK_clics_vistas_curso_cursos FOREIGN KEY (id_curso) REFERENCES dbo.cursos(id_curso)
);
GO

-- =========================================================
-- TABLA: interacciones_usuario_curso
-- Resumen agregado por usuario y curso
-- =========================================================

CREATE TABLE dbo.interacciones_usuario_curso (
    id_interaccion INT PRIMARY KEY,
    id_usuario INT NOT NULL,
    id_curso INT NOT NULL,
    fecha_inicio DATE NULL,
    fecha_ultimo_acceso DATE NULL,
    porcentaje_progreso DECIMAL(5,2) NOT NULL DEFAULT 0,
    completado BIT NOT NULL DEFAULT 0,
    valoracion_usuario DECIMAL(2,1) NULL,
    veces_accedido INT NOT NULL DEFAULT 0,
    tiempo_total_minutos INT NOT NULL DEFAULT 0,
    favorito BIT NOT NULL DEFAULT 0,
    abandonado BIT NOT NULL DEFAULT 0,
    CONSTRAINT FK_interacciones_usuario_curso_usuarios FOREIGN KEY (id_usuario) REFERENCES dbo.usuarios(id_usuario),
    CONSTRAINT FK_interacciones_usuario_curso_cursos FOREIGN KEY (id_curso) REFERENCES dbo.cursos(id_curso)
);
GO

-- =========================================================
-- TABLA: sesiones_aprendizaje
-- =========================================================

CREATE TABLE dbo.sesiones_aprendizaje (
    id_sesion INT PRIMARY KEY,
    id_usuario INT NOT NULL,
    id_curso INT NOT NULL,
    fecha_sesion DATETIME NOT NULL,
    duracion_minutos INT NOT NULL,
    dispositivo VARCHAR(30) NULL,
    origen_acceso VARCHAR(30) NULL,
    completada BIT NOT NULL DEFAULT 1,
    CONSTRAINT FK_sesiones_aprendizaje_usuarios FOREIGN KEY (id_usuario) REFERENCES dbo.usuarios(id_usuario),
    CONSTRAINT FK_sesiones_aprendizaje_cursos FOREIGN KEY (id_curso) REFERENCES dbo.cursos(id_curso)
);
GO

-- =========================================================
-- TABLA: valoraciones_curso
-- =========================================================

CREATE TABLE dbo.valoraciones_curso (
    id_valoracion INT PRIMARY KEY,
    id_usuario INT NOT NULL,
    id_curso INT NOT NULL,
    puntuacion DECIMAL(2,1) NOT NULL,
    comentario VARCHAR(300) NULL,
    fecha_valoracion DATE NOT NULL,
    CONSTRAINT FK_valoraciones_curso_usuarios FOREIGN KEY (id_usuario) REFERENCES dbo.usuarios(id_usuario),
    CONSTRAINT FK_valoraciones_curso_cursos FOREIGN KEY (id_curso) REFERENCES dbo.cursos(id_curso)
);
GO

-- =========================================================
-- TABLA: recomendaciones_generadas
-- =========================================================

CREATE TABLE dbo.recomendaciones_generadas (
    id_recomendacion INT PRIMARY KEY,
    id_usuario INT NOT NULL,
    id_curso INT NOT NULL,
    score_recomendacion DECIMAL(5,2) NULL,
    fecha_recomendacion DATETIME NOT NULL,
    clicado BIT NOT NULL DEFAULT 0,
    matriculado BIT NOT NULL DEFAULT 0,
    CONSTRAINT FK_recomendaciones_generadas_usuarios FOREIGN KEY (id_usuario) REFERENCES dbo.usuarios(id_usuario),
    CONSTRAINT FK_recomendaciones_generadas_cursos FOREIGN KEY (id_curso) REFERENCES dbo.cursos(id_curso)
);
GO

-- =========================================================
-- ÍNDICES
-- =========================================================

CREATE INDEX IX_interacciones_usuario ON dbo.interacciones_usuario_curso(id_usuario);
CREATE INDEX IX_interacciones_curso ON dbo.interacciones_usuario_curso(id_curso);
CREATE INDEX IX_interacciones_usuario_curso ON dbo.interacciones_usuario_curso(id_usuario, id_curso);

CREATE INDEX IX_sesiones_usuario ON dbo.sesiones_aprendizaje(id_usuario);
CREATE INDEX IX_sesiones_usuario_curso ON dbo.sesiones_aprendizaje(id_usuario, id_curso);

CREATE INDEX IX_clics_usuario ON dbo.clics_vistas_curso(id_usuario);
CREATE INDEX IX_clics_curso ON dbo.clics_vistas_curso(id_curso);
CREATE INDEX IX_clics_tipo ON dbo.clics_vistas_curso(tipo_evento);
CREATE INDEX IX_clics_usuario_curso ON dbo.clics_vistas_curso(id_usuario, id_curso);

CREATE INDEX IX_preferencias_usuario ON dbo.preferencias_usuario(id_usuario);
CREATE INDEX IX_preferencias_categoria ON dbo.preferencias_usuario(id_categoria);

CREATE INDEX IX_recomendaciones_usuario ON dbo.recomendaciones_generadas(id_usuario);
CREATE INDEX IX_valoraciones_usuario_curso ON dbo.valoraciones_curso(id_usuario, id_curso);
GO

-- =========================================================
-- DATOS: categorias
-- =========================================================

INSERT INTO dbo.categorias (id_categoria, nombre, descripcion) VALUES
(1, 'Programación', 'Cursos relacionados con desarrollo de software'),
(2, 'Data Science', 'Cursos de análisis de datos e inteligencia artificial'),
(3, 'Diseño UX/UI', 'Cursos de diseño de interfaces y experiencia de usuario'),
(4, 'Marketing Digital', 'Cursos de SEO, SEM y redes sociales'),
(5, 'Ciberseguridad', 'Cursos de seguridad informática'),
(6, 'Ofimática', 'Cursos de herramientas ofimáticas y productividad');
GO

-- =========================================================
-- DATOS: cursos
-- =========================================================

INSERT INTO dbo.cursos (id_curso, titulo, descripcion, id_categoria, nivel, duracion_horas, idioma, fecha_publicacion, puntuacion_media, total_valoraciones, activo) VALUES
(1, 'Python para principiantes', 'Introducción a Python desde cero', 1, 'Básico', 20, 'Español', '2025-01-10', 4.7, 120, 1),
(2, 'SQL y bases de datos', 'Consultas SQL y modelado relacional', 1, 'Intermedio', 18, 'Español', '2025-02-15', 4.5, 95, 1),
(3, 'Machine Learning básico', 'Fundamentos de aprendizaje automático', 2, 'Intermedio', 25, 'Español', '2025-03-01', 4.8, 140, 1),
(4, 'Power BI para analistas', 'Visualización y dashboards con Power BI', 2, 'Intermedio', 15, 'Español', '2025-03-12', 4.6, 80, 1),
(5, 'Diseño UX/UI con Figma', 'Diseño de interfaces modernas en Figma', 3, 'Básico', 16, 'Español', '2025-01-25', 4.4, 70, 1),
(6, 'Marketing digital desde cero', 'SEO, redes sociales y campañas online', 4, 'Básico', 22, 'Español', '2025-02-08', 4.3, 60, 1),
(7, 'Introducción a la ciberseguridad', 'Seguridad informática para principiantes', 5, 'Básico', 19, 'Español', '2025-02-20', 4.7, 90, 1),
(8, 'Excel avanzado', 'Funciones avanzadas, tablas dinámicas y automatización', 6, 'Intermedio', 14, 'Español', '2025-01-18', 4.5, 110, 1),
(9, 'Deep Learning aplicado', 'Redes neuronales y aplicaciones prácticas', 2, 'Avanzado', 30, 'Español', '2025-04-01', 4.9, 45, 1),
(10, 'JavaScript moderno', 'ES6, DOM y desarrollo frontend', 1, 'Intermedio', 24, 'Español', '2025-02-28', 4.6, 88, 1);
GO

-- =========================================================
-- DATOS: usuarios
-- =========================================================

INSERT INTO dbo.usuarios (id_usuario, nombre, email, edad, nivel_educativo, experiencia_previa, objetivo_aprendizaje, fecha_registro, pais, activo) VALUES
(1, 'Ana López', 'ana@example.com', 24, 'Universitario', 'Baja', 'Aprender programación', '2025-01-05', 'España', 1),
(2, 'Carlos Ruiz', 'carlos@example.com', 31, 'FP Superior', 'Media', 'Mejorar empleabilidad', '2025-01-10', 'España', 1),
(3, 'Lucía Gómez', 'lucia@example.com', 28, 'Universitario', 'Alta', 'Especializarse en IA', '2025-01-12', 'España', 1),
(4, 'Mario Torres', 'mario@example.com', 35, 'Universitario', 'Media', 'Cambiar de sector profesional', '2025-01-18', 'España', 1),
(5, 'Elena Martín', 'elena@example.com', 22, 'Bachillerato', 'Baja', 'Aprender diseño digital', '2025-01-20', 'España', 1),
(6, 'David Navarro', 'david@example.com', 40, 'FP Medio', 'Media', 'Actualizar conocimientos', '2025-01-25', 'España', 1),
(7, 'Sofía Pérez', 'sofia@example.com', 27, 'Universitario', 'Alta', 'Mejorar perfil analítico', '2025-02-01', 'España', 1),
(8, 'Javier Díaz', 'javier@example.com', 33, 'Universitario', 'Media', 'Aprender ciberseguridad', '2025-02-05', 'España', 1);
GO

-- =========================================================
-- DATOS: preferencias_usuario
-- =========================================================

INSERT INTO dbo.preferencias_usuario (id_preferencia, id_usuario, id_categoria, nivel_interes) VALUES
(1, 1, 1, 5),
(2, 1, 2, 3),
(3, 2, 1, 4),
(4, 2, 6, 5),
(5, 3, 2, 5),
(6, 3, 1, 4),
(7, 4, 2, 4),
(8, 4, 4, 3),
(9, 5, 3, 5),
(10, 5, 4, 4),
(11, 6, 6, 5),
(12, 6, 1, 3),
(13, 7, 2, 5),
(14, 7, 6, 4),
(15, 8, 5, 5),
(16, 8, 1, 3);
GO

-- =========================================================
-- DATOS: clics_vistas_curso
-- =========================================================

INSERT INTO dbo.clics_vistas_curso (id_evento, id_usuario, id_curso, tipo_evento, fecha_evento, origen, dispositivo, duracion_segundos) VALUES
(1, 1, 1, 'vista',      '2025-02-01T17:45:00', 'Inicio', 'Portátil', 45),
(2, 1, 1, 'inicio',     '2025-02-01T18:00:00', 'FichaCurso', 'Portátil', 120),
(3, 1, 1, 'progreso',   '2025-02-03T18:30:00', 'MisCursos', 'Portátil', 5400),
(4, 1, 1, 'completado', '2025-02-10T19:10:00', 'MisCursos', 'Portátil', 300),
(5, 1, 2, 'vista',      '2025-02-12T18:50:00', 'Buscador', 'Móvil', 30),
(6, 1, 2, 'inicio',     '2025-02-12T19:00:00', 'FichaCurso', 'Móvil', 60),
(7, 1, 2, 'progreso',   '2025-02-20T19:20:00', 'MisCursos', 'Móvil', 4200),
(8, 1, 3, 'vista',      '2025-03-01T17:00:00', 'Recomendado', 'Portátil', 50),
(9, 1, 3, 'inicio',     '2025-03-01T17:05:00', 'FichaCurso', 'Portátil', 90),
(10, 2, 8, 'vista',      '2025-02-01T19:45:00', 'Inicio', 'Portátil', 40),
(11, 2, 8, 'inicio',     '2025-02-01T20:00:00', 'FichaCurso', 'Portátil', 120),
(12, 2, 8, 'progreso',   '2025-02-04T20:00:00', 'MisCursos', 'Portátil', 6000),
(13, 2, 8, 'completado', '2025-02-08T21:00:00', 'MisCursos', 'Portátil', 240),
(14, 2, 2, 'vista',      '2025-02-10T20:00:00', 'Buscador', 'Portátil', 35),
(15, 2, 2, 'inicio',     '2025-02-10T20:15:00', 'FichaCurso', 'Portátil', 90),
(16, 2, 2, 'progreso',   '2025-02-15T20:30:00', 'MisCursos', 'Portátil', 6600),
(17, 2, 2, 'completado', '2025-02-18T21:20:00', 'MisCursos', 'Portátil', 300),
(18, 3, 3, 'vista',      '2025-02-05T16:45:00', 'Inicio', 'Portátil', 50),
(19, 3, 3, 'inicio',     '2025-02-05T17:00:00', 'FichaCurso', 'Portátil', 120),
(20, 3, 3, 'progreso',   '2025-02-12T17:15:00', 'MisCursos', 'Portátil', 7200),
(21, 3, 3, 'completado', '2025-02-25T18:30:00', 'MisCursos', 'Portátil', 240),
(22, 3, 9, 'vista',      '2025-03-01T17:15:00', 'Recomendado', 'Portátil', 55),
(23, 3, 9, 'inicio',     '2025-03-01T17:30:00', 'FichaCurso', 'Portátil', 120),
(24, 3, 9, 'progreso',   '2025-03-20T18:00:00', 'MisCursos', 'Portátil', 7800),
(25, 4, 4, 'vista',      '2025-02-12T20:30:00', 'Inicio', 'Tablet', 35),
(26, 4, 4, 'inicio',     '2025-02-12T20:45:00', 'FichaCurso', 'Tablet', 90),
(27, 4, 4, 'progreso',   '2025-02-20T21:10:00', 'MisCursos', 'Tablet', 4500),
(28, 4, 6, 'vista',      '2025-02-22T20:00:00', 'Buscador', 'Tablet', 40),
(29, 4, 6, 'inicio',     '2025-02-22T20:15:00', 'FichaCurso', 'Tablet', 80),
(30, 4, 6, 'progreso',   '2025-02-26T21:00:00', 'MisCursos', 'Tablet', 5400),
(31, 4, 6, 'completado', '2025-03-01T21:30:00', 'MisCursos', 'Tablet', 180),
(32, 5, 5, 'vista',      '2025-02-03T15:45:00', 'Inicio', 'Portátil', 50),
(33, 5, 5, 'inicio',     '2025-02-03T16:00:00', 'FichaCurso', 'Portátil', 120),
(34, 5, 5, 'progreso',   '2025-02-10T16:30:00', 'MisCursos', 'Portátil', 4800),
(35, 5, 5, 'completado', '2025-02-15T17:00:00', 'MisCursos', 'Portátil', 240),
(36, 5, 6, 'vista',      '2025-02-20T17:40:00', 'Recomendado', 'Portátil', 35),
(37, 5, 6, 'inicio',     '2025-02-20T18:00:00', 'FichaCurso', 'Portátil', 90),
(38, 5, 6, 'progreso',   '2025-02-28T18:30:00', 'MisCursos', 'Portátil', 3600),
(39, 6, 8, 'vista',      '2025-02-01T18:40:00', 'Inicio', 'Portátil', 30),
(40, 6, 8, 'inicio',     '2025-02-01T19:00:00', 'FichaCurso', 'Portátil', 120),
(41, 6, 8, 'progreso',   '2025-02-03T19:20:00', 'MisCursos', 'Portátil', 5700),
(42, 6, 8, 'completado', '2025-02-05T20:00:00', 'MisCursos', 'Portátil', 200),
(43, 6, 1, 'vista',      '2025-02-10T18:50:00', 'Buscador', 'Portátil', 25),
(44, 6, 1, 'inicio',     '2025-02-10T19:05:00', 'FichaCurso', 'Portátil', 80),
(45, 6, 1, 'progreso',   '2025-02-18T19:30:00', 'MisCursos', 'Portátil', 2400),
(46, 7, 3, 'vista',      '2025-02-14T17:40:00', 'Inicio', 'Portátil', 40),
(47, 7, 3, 'inicio',     '2025-02-14T18:00:00', 'FichaCurso', 'Portátil', 120),
(48, 7, 3, 'progreso',   '2025-02-21T18:30:00', 'MisCursos', 'Portátil', 8400),
(49, 7, 3, 'completado', '2025-03-01T19:15:00', 'MisCursos', 'Portátil', 240),
(50, 7, 4, 'vista',      '2025-03-02T18:00:00', 'Recomendado', 'Portátil', 35),
(51, 7, 4, 'inicio',     '2025-03-02T18:15:00', 'FichaCurso', 'Portátil', 90),
(52, 7, 4, 'progreso',   '2025-03-07T18:45:00', 'MisCursos', 'Portátil', 6000),
(53, 7, 4, 'completado', '2025-03-10T19:20:00', 'MisCursos', 'Portátil', 180),
(54, 7, 9, 'vista',      '2025-03-12T18:10:00', 'Recomendado', 'Portátil', 45),
(55, 7, 9, 'inicio',     '2025-03-12T18:20:00', 'FichaCurso', 'Portátil', 90),
(56, 7, 9, 'progreso',   '2025-03-25T19:00:00', 'MisCursos', 'Portátil', 5400),
(57, 8, 7, 'vista',      '2025-02-08T20:00:00', 'Inicio', 'Sobremesa', 35),
(58, 8, 7, 'inicio',     '2025-02-08T20:30:00', 'FichaCurso', 'Sobremesa', 120),
(59, 8, 7, 'progreso',   '2025-02-15T20:45:00', 'MisCursos', 'Sobremesa', 6600),
(60, 8, 7, 'completado', '2025-02-20T21:10:00', 'MisCursos', 'Sobremesa', 220),
(61, 8, 10, 'vista',      '2025-02-25T20:40:00', 'Buscador', 'Sobremesa', 30),
(62, 8, 10, 'inicio',     '2025-02-25T21:00:00', 'FichaCurso', 'Sobremesa', 80),
(63, 8, 10, 'progreso',   '2025-03-05T21:20:00', 'MisCursos', 'Sobremesa', 3000),
(64, 8, 1, 'vista',      '2025-03-10T20:00:00', 'Recomendado', 'Sobremesa', 25),
(65, 8, 1, 'inicio',     '2025-03-10T20:10:00', 'FichaCurso', 'Sobremesa', 60);
GO

-- =========================================================
-- DATOS: interacciones_usuario_curso
-- =========================================================

INSERT INTO dbo.interacciones_usuario_curso (
    id_interaccion, id_usuario, id_curso, fecha_inicio, fecha_ultimo_acceso,
    porcentaje_progreso, completado, valoracion_usuario, veces_accedido,
    tiempo_total_minutos, favorito, abandonado
) VALUES
(1, 1, 1, '2025-02-01', '2025-02-10', 100, 1, 5.0, 8, 900, 1, 0),
(2, 1, 2, '2025-02-12', '2025-02-20', 65, 0, 4.0, 5, 420, 0, 0),
(3, 1, 3, '2025-03-01', '2025-03-04', 20, 0, NULL, 2, 90, 0, 0),
(4, 2, 8, '2025-02-01', '2025-02-08', 100, 1, 4.5, 6, 700, 1, 0),
(5, 2, 2, '2025-02-10', '2025-02-18', 100, 1, 4.0, 7, 850, 1, 0),
(6, 2, 4, '2025-03-01', '2025-03-07', 40, 0, 3.5, 3, 180, 0, 0),
(7, 3, 3, '2025-02-05', '2025-02-25', 100, 1, 5.0, 10, 1200, 1, 0),
(8, 3, 9, '2025-03-01', '2025-03-20', 75, 0, 4.5, 6, 850, 1, 0),
(9, 3, 2, '2025-02-15', '2025-02-28', 100, 1, 4.5, 7, 780, 0, 0),
(10, 4, 4, '2025-02-12', '2025-02-20', 80, 0, 4.0, 5, 400, 0, 0),
(11, 4, 6, '2025-02-22', '2025-03-01', 100, 1, 4.0, 8, 950, 1, 0),
(12, 4, 3, '2025-03-05', '2025-03-08', 35, 0, NULL, 2, 100, 0, 1),
(13, 5, 5, '2025-02-03', '2025-02-15', 100, 1, 5.0, 9, 800, 1, 0),
(14, 5, 6, '2025-02-20', '2025-02-28', 70, 0, 4.0, 4, 260, 0, 0),
(15, 6, 8, '2025-02-01', '2025-02-05', 100, 1, 4.5, 6, 600, 1, 0),
(16, 6, 1, '2025-02-10', '2025-02-18', 45, 0, 3.5, 3, 200, 0, 0),
(17, 7, 3, '2025-02-14', '2025-03-01', 100, 1, 5.0, 11, 1300, 1, 0),
(18, 7, 4, '2025-03-02', '2025-03-10', 100, 1, 4.5, 7, 740, 1, 0),
(19, 7, 9, '2025-03-12', '2025-03-25', 60, 0, 4.0, 5, 500, 0, 0),
(20, 8, 7, '2025-02-08', '2025-02-20', 100, 1, 5.0, 8, 870, 1, 0),
(21, 8, 10, '2025-02-25', '2025-03-05', 55, 0, 4.0, 4, 300, 0, 0),
(22, 8, 1, '2025-03-10', '2025-03-15', 25, 0, NULL, 2, 120, 0, 0);
GO

-- =========================================================
-- DATOS: sesiones_aprendizaje
-- =========================================================

INSERT INTO dbo.sesiones_aprendizaje (id_sesion, id_usuario, id_curso, fecha_sesion, duracion_minutos, dispositivo, origen_acceso, completada) VALUES
(1, 1, 1, '2025-02-01T18:00:00', 120, 'Portátil', 'Web', 1),
(2, 1, 1, '2025-02-03T18:30:00', 90, 'Portátil', 'Web', 1),
(3, 1, 2, '2025-02-12T19:00:00', 75, 'Móvil', 'App', 1),
(4, 2, 8, '2025-02-01T20:00:00', 100, 'Portátil', 'Web', 1),
(5, 2, 2, '2025-02-11T20:15:00', 110, 'Portátil', 'Web', 1),
(6, 3, 3, '2025-02-05T17:00:00', 140, 'Portátil', 'Web', 1),
(7, 3, 9, '2025-03-05T17:30:00', 130, 'Portátil', 'Web', 1),
(8, 4, 6, '2025-02-24T21:00:00', 90, 'Tablet', 'App', 1),
(9, 5, 5, '2025-02-03T16:00:00', 80, 'Portátil', 'Web', 1),
(10, 6, 8, '2025-02-02T19:00:00', 95, 'Portátil', 'Web', 1),
(11, 7, 3, '2025-02-14T18:00:00', 150, 'Portátil', 'Web', 1),
(12, 7, 4, '2025-03-02T18:15:00', 100, 'Portátil', 'Web', 1),
(13, 8, 7, '2025-02-09T20:30:00', 110, 'Sobremesa', 'Web', 1),
(14, 8, 10, '2025-02-26T21:00:00', 70, 'Sobremesa', 'Web', 1);
GO

-- =========================================================
-- DATOS: valoraciones_curso
-- =========================================================

INSERT INTO dbo.valoraciones_curso (id_valoracion, id_usuario, id_curso, puntuacion, comentario, fecha_valoracion) VALUES
(1, 1, 1, 5.0, 'Muy buen curso para empezar', '2025-02-10'),
(2, 2, 8, 4.5, 'Muy útil para el trabajo', '2025-02-08'),
(3, 3, 3, 5.0, 'Excelente introducción al ML', '2025-02-25'),
(4, 3, 2, 4.5, 'Muy completo', '2025-02-28'),
(5, 4, 6, 4.0, 'Buen curso general', '2025-03-01'),
(6, 5, 5, 5.0, 'Perfecto para aprender diseño', '2025-02-15'),
(7, 6, 8, 4.5, 'Contenido muy práctico', '2025-02-05'),
(8, 7, 3, 5.0, 'Muy recomendable', '2025-03-01'),
(9, 7, 4, 4.5, 'Muy visual y útil', '2025-03-10'),
(10, 8, 7, 5.0, 'Muy interesante y claro', '2025-02-20');
GO

-- =========================================================
-- DATOS: recomendaciones_generadas
-- =========================================================

INSERT INTO dbo.recomendaciones_generadas (id_recomendacion, id_usuario, id_curso, score_recomendacion, fecha_recomendacion, clicado, matriculado) VALUES
(1, 1, 2, 0.91, '2025-02-11T10:00:00', 1, 1),
(2, 1, 3, 0.85, '2025-02-28T10:00:00', 1, 1),
(3, 2, 4, 0.80, '2025-02-27T09:00:00', 1, 1),
(4, 3, 9, 0.95, '2025-02-28T08:30:00', 1, 1),
(5, 4, 6, 0.88, '2025-02-21T11:00:00', 1, 1),
(6, 5, 6, 0.79, '2025-02-19T12:30:00', 1, 1),
(7, 6, 1, 0.74, '2025-02-09T13:00:00', 1, 1),
(8, 7, 4, 0.92, '2025-03-01T10:30:00', 1, 1),
(9, 7, 9, 0.90, '2025-03-11T09:45:00', 1, 1),
(10, 8, 10, 0.77, '2025-02-24T14:00:00', 1, 1);
GO

-- =========================================================
-- VISTA: resumen de usuarios
-- =========================================================

CREATE VIEW dbo.vw_resumen_usuarios AS
SELECT
    u.id_usuario,
    u.nombre,
    COUNT(DISTINCT i.id_curso) AS cursos_iniciados,
    SUM(CASE WHEN i.completado = 1 THEN 1 ELSE 0 END) AS cursos_completados,
    ROUND(COALESCE(AVG(i.porcentaje_progreso), 0), 2) AS progreso_medio,
    ROUND(COALESCE(AVG(i.valoracion_usuario), 0), 2) AS valoracion_media,
    COALESCE(SUM(i.veces_accedido), 0) AS total_accesos,
    COALESCE(SUM(i.tiempo_total_minutos), 0) AS tiempo_total_minutos,
    SUM(CASE WHEN i.abandonado = 1 THEN 1 ELSE 0 END) AS cursos_abandonados,
    SUM(CASE WHEN i.favorito = 1 THEN 1 ELSE 0 END) AS cursos_favoritos,
    COALESCE((
        SELECT ROUND(AVG(CAST(s.duracion_minutos AS DECIMAL(10,2))), 2)
        FROM dbo.sesiones_aprendizaje s
        WHERE s.id_usuario = u.id_usuario
    ), 0) AS duracion_media_sesion,
    COALESCE((
        SELECT COUNT(*)
        FROM dbo.clics_vistas_curso cv
        WHERE cv.id_usuario = u.id_usuario
          AND cv.tipo_evento = 'vista'
    ), 0) AS total_vistas_curso,
    COALESCE((
        SELECT COUNT(*)
        FROM dbo.clics_vistas_curso cv
        WHERE cv.id_usuario = u.id_usuario
          AND cv.tipo_evento = 'inicio'
    ), 0) AS total_inicios_curso,
    COALESCE((
        SELECT COUNT(*)
        FROM dbo.clics_vistas_curso cv
        WHERE cv.id_usuario = u.id_usuario
          AND cv.tipo_evento = 'completado'
    ), 0) AS total_cursos_completados_evento
FROM dbo.usuarios u
LEFT JOIN dbo.interacciones_usuario_curso i
    ON u.id_usuario = i.id_usuario
GROUP BY u.id_usuario, u.nombre;
GO

-- =========================================================
-- CONSULTAS DE APOYO (opcionales)
-- =========================================================
-- SELECT * FROM dbo.vw_resumen_usuarios;
-- SELECT * FROM dbo.usuarios;
-- SELECT * FROM dbo.cursos;
