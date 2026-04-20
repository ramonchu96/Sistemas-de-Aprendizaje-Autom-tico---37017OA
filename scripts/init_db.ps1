Start-Sleep -Seconds 25

docker exec -i sqlserver_local /opt/mssql-tools18/bin/sqlcmd `
  -S localhost -U sa -P 'TuPasswordSegura123!' -C `
  -i /docker-entrypoint-initdb.d/PlataformaEducativaRecomendador.sql

docker exec -i sqlserver_local /opt/mssql-tools18/bin/sqlcmd `
  -S localhost -U sa -P 'TuPasswordSegura123!' -C `
  -i /docker-entrypoint-initdb.d/02_views_ml.sql
