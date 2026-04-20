USE PlataformaEducativaRecomendador;
GO

IF OBJECT_ID('dbo.vw_dataset_clustering_usuarios', 'V') IS NOT NULL DROP VIEW dbo.vw_dataset_clustering_usuarios;
GO

CREATE VIEW dbo.vw_dataset_clustering_usuarios AS
SELECT
    u.id_usuario,
    u.edad,
    COUNT(DISTINCT i.id_curso) AS cursos_iniciados,
    SUM(CASE WHEN i.completado = 1 THEN 1 ELSE 0 END) AS cursos_completados,
    ROUND(COALESCE(AVG(i.porcentaje_progreso), 0), 2) AS progreso_medio,
    ROUND(COALESCE(AVG(i.valoracion_usuario), 0), 2) AS valoracion_media,
    COALESCE(SUM(i.veces_accedido), 0) AS total_accesos,
    COALESCE(SUM(i.tiempo_total_minutos), 0) AS tiempo_total_minutos,
    SUM(CASE WHEN i.favorito = 1 THEN 1 ELSE 0 END) AS total_favoritos,
    SUM(CASE WHEN i.abandonado = 1 THEN 1 ELSE 0 END) AS total_abandonados,
    COALESCE((
        SELECT ROUND(AVG(CAST(s.duracion_minutos AS DECIMAL(10,2))), 2)
        FROM dbo.sesiones_aprendizaje s
        WHERE s.id_usuario = u.id_usuario
    ), 0) AS duracion_media_sesion,
    COALESCE((
        SELECT COUNT(*)
        FROM dbo.sesiones_aprendizaje s
        WHERE s.id_usuario = u.id_usuario
    ), 0) AS total_sesiones,
    COALESCE((
        SELECT COUNT(*)
        FROM dbo.clics_vistas_curso cv
        WHERE cv.id_usuario = u.id_usuario
          AND cv.tipo_evento = 'vista'
    ), 0) AS total_vistas,
    COALESCE((
        SELECT COUNT(*)
        FROM dbo.clics_vistas_curso cv
        WHERE cv.id_usuario = u.id_usuario
          AND cv.tipo_evento = 'inicio'
    ), 0) AS total_inicios,
    COALESCE((
        SELECT COUNT(*)
        FROM dbo.clics_vistas_curso cv
        WHERE cv.id_usuario = u.id_usuario
          AND cv.tipo_evento = 'completado'
    ), 0) AS total_completados_evento
FROM dbo.usuarios u
LEFT JOIN dbo.interacciones_usuario_curso i
    ON u.id_usuario = i.id_usuario
GROUP BY u.id_usuario, u.edad;
GO

IF OBJECT_ID('dbo.vw_usuario_curso_score', 'V') IS NOT NULL DROP VIEW dbo.vw_usuario_curso_score;
GO

CREATE VIEW dbo.vw_usuario_curso_score AS
SELECT
    i.id_usuario,
    i.id_curso,
    ROUND(
        (
            COALESCE(i.porcentaje_progreso, 0) * 0.4 +
            COALESCE(i.valoracion_usuario, 0) * 20 * 0.3 +
            COALESCE(i.veces_accedido, 0) * 2 * 0.2 +
            CASE WHEN i.completado = 1 THEN 10 ELSE 0 END * 0.1
        ), 2
    ) AS score_interaccion
FROM dbo.interacciones_usuario_curso i;
GO
