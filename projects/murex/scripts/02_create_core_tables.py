
from pathlib import Path
import duckdb

# ==========================================
# MUREX DATAMART - CORE TABLES
# ==========================================

# Directorio principal del proyecto
PROJECT_DIR = Path(__file__).resolve().parents[1]

# Rutas de archivos
DB_PATH = PROJECT_DIR / "database" / "murex_datamart.duckdb"
SQL_PATH = PROJECT_DIR / "sql" / "06_duckdb_schema.sql"

# Validar archivos
if not DB_PATH.exists():
    raise FileNotFoundError(f"Database not found: {DB_PATH}")

if not SQL_PATH.exists():
    raise FileNotFoundError(f"SQL file not found: {SQL_PATH}")

# Leer script SQL
sql_script = SQL_PATH.read_text(encoding="utf-8")

# Conectar a DuckDB
con = duckdb.connect(str(DB_PATH))

try:
    # Ejecutar estructura de tablas
    con.execute(sql_script)

    print("====================================")
    print("MUREX DATAMART - CORE TABLES")
    print("====================================")
    print("SQL executed successfully!")

    # Consultar tablas creadas
    tables = con.execute("""
        SELECT table_schema, table_name
        FROM information_schema.tables
        WHERE table_schema = 'core'
        ORDER BY table_name
    """).fetchall()

    print("\nTables created:")

    for schema, table in tables:
        print(f"{schema}.{table}")

    print(f"\nTotal tables: {len(tables)}")

finally:
    con.close()
