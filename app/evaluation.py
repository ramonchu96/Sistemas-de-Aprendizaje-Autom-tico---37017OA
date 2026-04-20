from __future__ import annotations

from typing import Any

import pandas as pd
from sklearn.cluster import KMeans
from sklearn.metrics import silhouette_score
from sklearn.metrics.pairwise import cosine_similarity
from sklearn.preprocessing import StandardScaler

from app.services import CLUSTER_COLUMNS, cargar_dataset_clustering, cargar_scores_usuario_curso


def evaluar_clustering() -> dict[str, Any]:
    df = cargar_dataset_clustering()
    if df.empty or len(df) < 3:
        return {
            "usuarios_evaluados": len(df),
            "n_clusters": 0,
            "silhouette_score": None,
            "mensaje": "No hay suficientes usuarios para calcular Silhouette."
        }

    X = df[CLUSTER_COLUMNS].fillna(0)
    scaler = StandardScaler()
    X_scaled = scaler.fit_transform(X)
    n_clusters = min(4, len(df) - 1)
    if n_clusters < 2:
        return {
            "usuarios_evaluados": len(df),
            "n_clusters": n_clusters,
            "silhouette_score": None,
            "mensaje": "No hay suficientes clusters válidos para evaluar."
        }

    model = KMeans(n_clusters=n_clusters, random_state=42, n_init=10)
    labels = model.fit_predict(X_scaled)
    score = silhouette_score(X_scaled, labels)
    return {
        "usuarios_evaluados": int(len(df)),
        "n_clusters": int(n_clusters),
        "silhouette_score": round(float(score), 4),
        "mensaje": "Valor más cercano a 1 indica mejor separación entre clusters."
    }


def _recomendar_holdout(matriz: pd.DataFrame, id_usuario: int, top_n: int) -> list[int]:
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

    return [curso for curso, _ in sorted(puntuaciones.items(), key=lambda x: x[1], reverse=True)[:top_n]]


def evaluar_recomendador(top_k: int = 5) -> dict[str, Any]:
    scores_df = cargar_scores_usuario_curso()
    if scores_df.empty:
        return {
            "usuarios_evaluados": 0,
            "precision_at_k": None,
            "hit_rate": None,
            "mensaje": "No hay datos suficientes para evaluar el recomendador."
        }

    matriz_original = scores_df.pivot_table(index="id_usuario", columns="id_curso", values="score_interaccion", fill_value=0)

    total = 0
    hits = 0
    precision_sum = 0.0

    for id_usuario in matriz_original.index:
        fila = matriz_original.loc[id_usuario]
        items_positivos = fila[fila > 0].sort_values(ascending=False)
        if len(items_positivos) < 2:
            continue

        item_oculto = int(items_positivos.index[0])
        matriz = matriz_original.copy()
        matriz.loc[id_usuario, item_oculto] = 0

        recomendaciones = _recomendar_holdout(matriz, int(id_usuario), top_k)
        total += 1
        if item_oculto in recomendaciones:
            hits += 1
            precision_sum += 1.0 / top_k

    if total == 0:
        return {
            "usuarios_evaluados": 0,
            "precision_at_k": None,
            "hit_rate": None,
            "mensaje": "No hay usuarios con suficientes interacciones para la validación hold-out."
        }

    return {
        "usuarios_evaluados": total,
        "top_k": int(top_k),
        "precision_at_k": round(float(precision_sum / total), 4),
        "hit_rate": round(float(hits / total), 4),
        "mensaje": "Se oculta un curso histórico por usuario y se verifica si aparece en el top K recomendado."
    }


def evaluar_sistema(top_k: int = 5) -> dict[str, Any]:
    return {
        "clustering": evaluar_clustering(),
        "recomendador": evaluar_recomendador(top_k=top_k)
    }
