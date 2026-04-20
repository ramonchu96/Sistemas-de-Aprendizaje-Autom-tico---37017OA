import os
import requests
import pandas as pd
import streamlit as st
import plotly.express as px

API_BASE_URL = os.getenv("API_BASE_URL", "http://localhost:8000")

st.set_page_config(page_title="Sistema de Recomendación", layout="wide")
st.title("Sistema de recomendación de cursos")
st.caption("Interfaz visual para recomendaciones en tiempo real y evaluación del sistema")


def get_json(path: str, params=None):
    response = requests.get(f"{API_BASE_URL}{path}", params=params, timeout=30)
    response.raise_for_status()
    return response.json()


try:
    health = get_json("/health/db")
    st.success(f"Conectado a {health['database']} en {health['server']}")
except Exception as e:
    st.error(f"No se pudo conectar con la API: {e}")
    st.stop()

# =========================================================
# EVALUACIÓN DEL SISTEMA
# =========================================================
st.subheader("Evaluación y optimización")
top_k_eval = st.slider("Top K para evaluación", 1, 10, 5)

if st.button("Calcular métricas"):
    data = get_json("/evaluacion", params={"top_k": top_k_eval})

    c1, c2, c3 = st.columns(3)
    silhouette_value = data["clustering"].get("silhouette_score") or 0
    precision_value = data["recomendador"].get("precision_at_k") or 0
    hit_rate_value = data["recomendador"].get("hit_rate") or 0

    c1.metric("Silhouette", silhouette_value)
    c2.metric("Precision@K", precision_value)
    c3.metric("Hit Rate", hit_rate_value)

    metricas_df = pd.DataFrame(
        {
            "Métrica": ["Silhouette", "Precision@K", "Hit Rate"],
            "Valor": [silhouette_value, precision_value, hit_rate_value],
        }
    )

    fig_metricas = px.bar(
        metricas_df,
        x="Métrica",
        y="Valor",
        title="Métricas del sistema",
        text="Valor"
    )
    st.plotly_chart(fig_metricas, use_container_width=True)

    with st.expander("Detalle de evaluación"):
        st.json(data)

st.divider()

# =========================================================
# DATOS GENERALES
# =========================================================
usuarios = get_json("/usuarios")
usuarios_df = pd.DataFrame(usuarios)

clusters_json = get_json("/clusters")
clusters_df = pd.DataFrame(clusters_json)

usuario_map = {f"{u['id_usuario']} - {u['nombre']}": u['id_usuario'] for u in usuarios}
usuario_label = st.selectbox("Selecciona un usuario", list(usuario_map.keys()))
user_id = usuario_map[usuario_label]
top_n = st.slider("Número de recomendaciones", 1, 10, 5)

# =========================================================
# BLOQUE USUARIO + RECOMENDACIONES
# =========================================================
col1, col2 = st.columns([1, 2])

with col1:
    st.subheader("Cluster del usuario")
    cluster_data = get_json(f"/usuarios/{user_id}/cluster")
    st.write("**Cluster asignado:**", cluster_data["cluster"])
    st.json(cluster_data["resumen"])

    if not clusters_df.empty:
        resumen_usuario = cluster_data["resumen"]
        medias = {
            "cursos_iniciados": clusters_df["cursos_iniciados"].mean(),
            "cursos_completados": clusters_df["cursos_completados"].mean(),
            "progreso_medio": clusters_df["progreso_medio"].mean(),
        }

        comparativa_df = pd.DataFrame(
            {
                "Indicador": ["Cursos iniciados", "Cursos completados", "Progreso medio"],
                "Usuario": [
                    resumen_usuario["cursos_iniciados"],
                    resumen_usuario["cursos_completados"],
                    resumen_usuario["progreso_medio"],
                ],
                "Media sistema": [
                    medias["cursos_iniciados"],
                    medias["cursos_completados"],
                    medias["progreso_medio"],
                ],
            }
        )

        fig_comparativa = px.bar(
            comparativa_df,
            x="Indicador",
            y=["Usuario", "Media sistema"],
            barmode="group",
            title="Comparativa del usuario con la media del sistema"
        )
        st.plotly_chart(fig_comparativa, use_container_width=True)

with col2:
    st.subheader("Recomendaciones en tiempo real")
    recomendaciones = get_json(f"/usuarios/{user_id}/recomendaciones", params={"top_n": top_n})
    st.write("Usuarios similares:", recomendaciones["usuarios_similares"])
    recs_df = pd.DataFrame(recomendaciones["recomendaciones"])

    if recs_df.empty:
        st.info("No hay recomendaciones disponibles para este usuario.")
    else:
        st.dataframe(recs_df, use_container_width=True)

        if "titulo" in recs_df.columns and "score_recomendacion" in recs_df.columns:
            fig_recs = px.bar(
                recs_df,
                x="titulo",
                y="score_recomendacion",
                title="Peso de las recomendaciones",
                text="score_recomendacion"
            )
            st.plotly_chart(fig_recs, use_container_width=True)

st.divider()

# =========================================================
# VISIÓN GLOBAL DEL SISTEMA
# =========================================================
st.subheader("Visión global del comportamiento de usuarios")

col_g1, col_g2 = st.columns(2)

with col_g1:
    st.markdown("#### Distribución de usuarios por cluster")
    if not clusters_df.empty and "cluster" in clusters_df.columns:
        cluster_count_df = (
            clusters_df["cluster"]
            .value_counts()
            .sort_index()
            .rename_axis("cluster")
            .reset_index(name="usuarios")
        )
        cluster_count_df["cluster"] = cluster_count_df["cluster"].astype(str)

        fig_pie = px.pie(
            cluster_count_df,
            names="cluster",
            values="usuarios",
            title="Usuarios por cluster"
        )
        st.plotly_chart(fig_pie, use_container_width=True)
    else:
        st.info("No hay datos de clusters para representar.")

with col_g2:
    st.markdown("#### Progreso medio por cluster")
    if not clusters_df.empty and {"cluster", "progreso_medio"}.issubset(clusters_df.columns):
        progreso_cluster_df = (
            clusters_df.groupby("cluster", as_index=False)["progreso_medio"]
            .mean()
            .sort_values("cluster")
        )

        fig_progreso = px.bar(
            progreso_cluster_df,
            x="cluster",
            y="progreso_medio",
            title="Progreso medio por cluster",
            text="progreso_medio"
        )
        st.plotly_chart(fig_progreso, use_container_width=True)
    else:
        st.info("No hay datos suficientes para representar el progreso medio.")

st.divider()

# =========================================================
# SCATTER PLOT DE COMPORTAMIENTO
# =========================================================
st.subheader("Análisis visual del comportamiento")

if not clusters_df.empty and {"cluster", "cursos_iniciados", "progreso_medio", "cursos_completados"}.issubset(clusters_df.columns):
    scatter_fig = px.scatter(
        clusters_df,
        x="cursos_iniciados",
        y="progreso_medio",
        color="cluster",
        size="cursos_completados",
        hover_data=["id_usuario"],
        title="Relación entre cursos iniciados y progreso medio"
    )
    st.plotly_chart(scatter_fig, use_container_width=True)
else:
    st.info("No hay datos suficientes para generar el scatter plot.")

st.divider()

# =========================================================
# HEATMAP DE MEDIAS POR CLUSTER
# =========================================================
st.subheader("Heatmap de comportamiento por cluster")

if not clusters_df.empty and {"cluster", "cursos_iniciados", "cursos_completados", "progreso_medio"}.issubset(clusters_df.columns):
    heatmap_df = (
        clusters_df.groupby("cluster", as_index=False)[
            ["cursos_iniciados", "cursos_completados", "progreso_medio"]
        ]
        .mean()
        .set_index("cluster")
    )

    fig_heatmap = px.imshow(
        heatmap_df,
        text_auto=True,
        aspect="auto",
        title="Medias por cluster"
    )
    st.plotly_chart(fig_heatmap, use_container_width=True)
else:
    st.info("No hay datos suficientes para generar el heatmap.")

st.divider()

# =========================================================
# TABLAS DETALLADAS
# =========================================================
col_a, col_b = st.columns(2)

with col_a:
    st.subheader("Usuarios")
    st.dataframe(usuarios_df, use_container_width=True)

with col_b:
    st.subheader("Clusters calculados")
    st.dataframe(clusters_df, use_container_width=True)