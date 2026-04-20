#!/usr/bin/env bash
set -e

echo "Esperando a que SQL Server acepte conexiones..."
sleep 25

docker exec -i sqlserver_local /opt/mssql-tools18/bin/sqlcmd \
  -S localhost -U sa -P 'TuPasswordSegura123!' -C \
  -i /docker-entrypoint-initdb.d/PlataformaEducativaRecomendador.sql

docker exec -i sqlserver_local /opt/mssql-tools18/bin/sqlcmd \
  -S localhost -U sa -P 'TuPasswordSegura123!' -C \
  -i /docker-entrypoint-initdb.d/02_views_ml.sql

echo "Base de datos y vistas creadas correctamente."
