from fastapi import FastAPI, HTTPException

from app.database import check_connection
from app.evaluation import evaluar_sistema
from app.schemas import ClusterOut, CursoOut, RecomendacionesOut, UsuarioOut
from app.services import cargar_cursos, cargar_usuarios, listar_clusters, obtener_cluster_usuario, recomendar_cursos_usuario

app = FastAPI(title="Sistema de Recomendación de Cursos")


@app.get("/")
def home():
    return {
        "mensaje": "API del sistema de recomendación activa",
        "endpoints": [
            "/health/db",
            "/usuarios",
            "/cursos",
            "/clusters",
            "/usuarios/{id_usuario}/cluster",
            "/usuarios/{id_usuario}/recomendaciones",
            "/evaluacion",
        ],
    }


@app.get("/health/db")
def health_db():
    try:
        return {"ok": True, **check_connection()}
    except Exception as e:
        raise HTTPException(status_code=500, detail=str(e))


@app.get("/usuarios", response_model=list[UsuarioOut])
def usuarios():
    try:
        return cargar_usuarios()
    except Exception as e:
        raise HTTPException(status_code=500, detail=str(e))


@app.get("/cursos", response_model=list[CursoOut])
def cursos():
    try:
        return cargar_cursos().to_dict(orient="records")
    except Exception as e:
        raise HTTPException(status_code=500, detail=str(e))


@app.get("/clusters")
def clusters():
    try:
        return listar_clusters()
    except Exception as e:
        raise HTTPException(status_code=500, detail=str(e))


@app.get("/usuarios/{id_usuario}/cluster", response_model=ClusterOut)
def cluster_usuario(id_usuario: int):
    try:
        result = obtener_cluster_usuario(id_usuario)
        if not result:
            raise HTTPException(status_code=404, detail="Usuario no encontrado o dataset vacío")
        return result
    except HTTPException:
        raise
    except Exception as e:
        raise HTTPException(status_code=500, detail=str(e))


@app.get("/usuarios/{id_usuario}/recomendaciones", response_model=RecomendacionesOut)
def recomendaciones(id_usuario: int, top_n: int = 5):
    try:
        result = recomendar_cursos_usuario(id_usuario, top_n)
        if not result:
            raise HTTPException(status_code=404, detail="No se pudieron generar recomendaciones para ese usuario")
        return result
    except HTTPException:
        raise
    except Exception as e:
        raise HTTPException(status_code=500, detail=str(e))


@app.get("/evaluacion")
def evaluacion(top_k: int = 5):
    try:
        return evaluar_sistema(top_k=top_k)
    except Exception as e:
        raise HTTPException(status_code=500, detail=str(e))
