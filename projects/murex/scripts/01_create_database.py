
from pathlib import Path
import duckdb

# Directorio raíz del proyecto MUREX
PROJECT_ROOT = Path(__file__).resolve().parents[1]

# Ubicación de la base de datos
DB_DIR = PROJECT_ROOT / "database"
DB_DIR.mkdir(exist_ok=True)

DB_PATH = DB_DIR / "murex_datamart.duckdb"

# Crear o abrir la base de datos
con = duckdb.connect(str(DB_PATH))

# Crear esquemas analíticos
con.execute("CREATE SCHEMA IF NOT EXISTS staging")
con.execute("CREATE SCHEMA IF NOT EXISTS core")
con.execute("CREATE SCHEMA IF NOT EXISTS reporting")

# Verificar esquemas
schemas = con.execute("""
    SELECT schema_name
    FROM information_schema.schemata
    WHERE schema_name IN ('staging', 'core', 'reporting')
    ORDER BY schema_name
""").fetchall()

print("MUREX DataMart creado correctamente")
print(f"Base de datos: {DB_PATH}")
print("\nEsquemas creados:")

for schema in schemas:
    print(f" - {schema[0]}")

con.close()
