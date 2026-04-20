from typing import List, Optional
from pydantic import BaseModel


class UsuarioOut(BaseModel):
    id_usuario: int
    nombre: str
    email: str
    edad: Optional[int] = None
    objetivo_aprendizaje: Optional[str] = None


class CursoOut(BaseModel):
    id_curso: int
    titulo: str
    descripcion: Optional[str] = None
    categoria: str
    nivel: Optional[str] = None
    duracion_horas: Optional[float] = None
    puntuacion_media: Optional[float] = None


class ClusterResumenOut(BaseModel):
    cursos_iniciados: int
    cursos_completados: int
    progreso_medio: float
    valoracion_media: float
    tiempo_total_minutos: int
    total_sesiones: int


class ClusterOut(BaseModel):
    id_usuario: int
    cluster: int
    resumen: ClusterResumenOut


class RecomendacionItemOut(BaseModel):
    id_curso: int
    titulo: str
    descripcion: Optional[str] = None
    categoria: str
    nivel: Optional[str] = None
    duracion_horas: Optional[float] = None
    puntuacion_media: Optional[float] = None
    score_recomendacion: float


class RecomendacionesOut(BaseModel):
    id_usuario: int
    usuarios_similares: List[int]
    recomendaciones: List[RecomendacionItemOut]
