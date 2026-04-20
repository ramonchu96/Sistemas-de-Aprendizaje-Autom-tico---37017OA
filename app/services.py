from __future__ import annotations

from typing import Any

import pandas as pd
from sklearn.cluster import KMeans
from sklearn.metrics.pairwise import cosine_similarity
from sklearn.preprocessing import StandardScaler
from sqlalchemy import text

from app.database import engine

CLUSTER_COLUMNS = [
    "edad",
    "cursos_iniciados",
    "cursos_completados",
    "progreso_medio",
    "valoracion_media",
    "total_accesos",
    "tiempo_total_minutos",
    "total_favoritos",
    "total_abandonados",
    "duracion_media_sesion",
    "total_sesiones",
    "total_vistas",
    "total_inicios",
    "total_completados_evento",
]


def cargar_usuarios() -> list[dict[str, Any]]:
    query = text("""
        SELECT id_usuario, nombre, email, edad, objetivo_aprendizaje
        FROM dbo.usuarios
        WHERE activo = 1
        ORDER BY id_usuario
    """)
    with engine.connect() as conn:
        rows = conn.execute(query).mappings().all()
    return [dict(r) for r in rows]


def cargar_cursos() -> pd.DataFrame:
    query = text("""
        SELECT
            c.id_curso,
            c.titulo,
            c.descripcion,
            c.nivel,
            cat.nombre AS categoria,
            c.duracion_horas,
            c.puntuacion_media
        FROM dbo.cursos c
        JOIN dbo.categorias cat ON cat.id_categoria = c.id_categoria
        WHERE c.activo = 1
    """)
    with engine.connect() as conn:
        return pd.read_sql(query, conn)


def cargar_dataset_clustering() -> pd.DataFrame:
    query = text("""
        SELECT
            id_usuario,
            edad,
            cursos_iniciados,
            cursos_completados,
            progreso_medio,
            valoracion_media,
            total_accesos,
            tiempo_total_minutos,
            total_favoritos,
            total_abandonados,
            duracion_media_sesion,
            total_sesiones,
            total_vistas,
            total_inicios,
            total_completados_evento
        FROM dbo.vw_dataset_clustering_usuarios
    """)
    with engine.connect() as conn:
        return pd.read_sql(query, conn)


def cargar_scores_usuario_curso() -> pd.DataFrame:
    query = text("""
        SELECT id_usuario, id_curso, score_interaccion
        FROM dbo.vw_usuario_curso_score
    """)
    with engine.connect() as conn:
        return pd.read_sql(query, conn)


def entrenar_clustering() -> pd.DataFrame:
    df = cargar_dataset_clustering()
    if df.empty:
        return df

    X = df[CLUSTER_COLUMNS].fillna(0)
    scaler = StandardScaler()
    X_scaled = scaler.fit_transform(X)
    n_clusters = min(4, len(df)) if len(df) > 1 else 1
    model = KMeans(n_clusters=n_clusters, random_state=42, n_init=10)
    df["cluster"] = model.fit_predict(X_scaled)
    return df


def obtener_cluster_usuario(id_usuario: int) -> dict[str, Any] | None:
    df = entrenar_clustering()
    usuario = df[df["id_usuario"] == id_usuario]
    if usuario.empty:
        return None
    row = usuario.iloc[0]
    return {
        "id_usuario": int(row["id_usuario"]),
        "cluster": int(row["cluster"]),
        "resumen": {
            "cursos_iniciados": int(row["cursos_iniciados"]),
            "cursos_completados": int(row["cursos_completados"]),
            "progreso_medio": float(row["progreso_medio"]),
            "valoracion_media": float(row["valoracion_media"]),
            "tiempo_total_minutos": int(row["tiempo_total_minutos"]),
            "total_sesiones": int(row["total_sesiones"]),
        },
    }


def listar_clusters() -> list[dict[str, Any]]:
    df = entrenar_clustering()
    if df.empty:
        return []
    salida = []
    for _, row in df.iterrows():
        salida.append({
            "id_usuario": int(row["id_usuario"]),
            "cluster": int(row["cluster"]),
            "cursos_iniciados": int(row["cursos_iniciados"]),
            "cursos_completados": int(row["cursos_completados"]),
            "progreso_medio": float(row["progreso_medio"]),
        })
    return salida


def recomendar_cursos_usuario(id_usuario: int, top_n: int = 5) -> dict[str, Any] | None:
    scores_df = cargar_scores_usuario_curso()
    cursos_df = cargar_cursos()
    if scores_df.empty:
        return None

    matriz = scores_df.pivot_table(index="id_usuario", columns="id_curso", values="score_interaccion", fill_value=0)
    if id_usuario not in matriz.index:
        return None

    similitud = cosine_similarity(matriz)
    similitud_df = pd.DataFrame(similitud, index=matriz.index, columns=matriz.index)
    usuarios_similares = similitud_df[id_usuario].sort_values(ascending=False).drop(id_usuario).head(3).index.tolist()

    cursos_usuario = set(matriz.loc[id_usuario][matriz.loc[id_usuario] > 0].index)
    puntuaciones: dict[int, float] = {}

    for usuario_similar in usuarios_similares:
        cursos_similar = matriz.loc[usuario_similar]
        for id_curso, score in cursos_similar.items():
            if id_curso not in cursos_usuario and score > 0:
                puntuaciones[int(id_curso)] = puntuaciones.get(int(id_curso), 0.0) + float(score)

    cursos_recomendados = sorted(puntuaciones.items(), key=lambda x: x[1], reverse=True)[:top_n]
    recomendaciones = []
    for id_curso, score in cursos_recomendados:
        curso = cursos_df[cursos_df["id_curso"] == id_curso]
        if curso.empty:
            continue
        row = curso.iloc[0]
        recomendaciones.append({
            "id_curso": int(row["id_curso"]),
            "titulo": str(row["titulo"]),
            "descripcion": None if pd.isna(row["descripcion"]) else str(row["descripcion"]),
            "categoria": str(row["categoria"]),
            "nivel": None if pd.isna(row["nivel"]) else str(row["nivel"]),
            "duracion_horas": None if pd.isna(row["duracion_horas"]) else float(row["duracion_horas"]),
            "puntuacion_media": None if pd.isna(row["puntuacion_media"]) else float(row["puntuacion_media"]),
            "score_recomendacion": round(float(score), 2),
        })

    return {
        "id_usuario": id_usuario,
        "usuarios_similares": [int(u) for u in usuarios_similares],
        "recomendaciones": recomendaciones,
    }
