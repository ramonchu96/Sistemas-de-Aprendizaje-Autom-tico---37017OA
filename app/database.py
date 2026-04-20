import os
from urllib.parse import quote_plus

from dotenv import load_dotenv
from sqlalchemy import create_engine, text

load_dotenv()

DB_SERVER = os.getenv("DB_SERVER", "localhost,1433")
DB_NAME = os.getenv("DB_NAME", "PlataformaEducativaRecomendador")
DB_USER = os.getenv("DB_USER", "sa")
DB_PASSWORD = os.getenv("DB_PASSWORD", "TuPasswordSegura123!")
DB_DRIVER = os.getenv("DB_DRIVER", "ODBC Driver 18 for SQL Server")

connection_string = (
    f"DRIVER={{{DB_DRIVER}}};"
    f"SERVER={DB_SERVER};"
    f"DATABASE={DB_NAME};"
    f"UID={DB_USER};"
    f"PWD={DB_PASSWORD};"
    "Encrypt=no;"
    "TrustServerCertificate=yes;"
)

DATABASE_URL = f"mssql+pyodbc:///?odbc_connect={quote_plus(connection_string)}"
engine = create_engine(DATABASE_URL, pool_pre_ping=True, future=True)


def check_connection() -> dict:
    with engine.connect() as conn:
        result = conn.execute(text("SELECT DB_NAME() AS database_name, @@SERVERNAME AS server_name"))
        row = result.mappings().first()
        return {
            "database": row["database_name"],
            "server": row["server_name"],
        }
