# Proyecto completo: FastAPI + SQL Server + Streamlit + Docker

Este proyecto incluye:

- API REST con FastAPI
- SQL Server en Docker
- interfaz visual con Streamlit para mostrar recomendaciones en tiempo real
- base de datos con tablas e inserciones
- vistas para clustering y recomendación
- evaluación del sistema con índice de Silhouette y Precisión@K

## Servicios

- API: `http://localhost:8000`
- Swagger: `http://localhost:8000/docs`
- Streamlit: `http://localhost:8501`

## Arranque

```bash
docker compose up -d --build
```

Luego inicializa la base de datos.

### PowerShell
```powershell
./scripts/init_db.ps1
```

### Bash
```bash
./scripts/init_db.sh
```

## Endpoints

- `/health/db`
- `/usuarios`
- `/cursos`
- `/clusters`
- `/usuarios/{id_usuario}/cluster`
- `/usuarios/{id_usuario}/recomendaciones?top_n=5`
- `/evaluacion?top_k=5`

## Evaluación

### Clustering
Calcula el índice de Silhouette usando el dataset generado desde `vw_dataset_clustering_usuarios`.

### Recomendador
Se usa una validación hold-out simple:

- se oculta un curso histórico por usuario,
- se recomiendan cursos con el resto de interacciones,
- se mide si el curso oculto aparece en el Top K.

Métricas:

- `silhouette_score`
- `precision_at_k`
- `hit_rate`
