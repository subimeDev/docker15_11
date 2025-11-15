from flask import Flask, jsonify
import mysql.connector

# -----------------------------------------------------------
# Inicialización de la aplicación Flask
# -----------------------------------------------------------
app = Flask(__name__)

# -----------------------------------------------------------
# Función para obtener una conexión a la base de datos MySQL
# -----------------------------------------------------------
def get_connection():
    """
    Crea y retorna una conexión a la base de datos MySQL.
    
    host="db" hace referencia al nombre del servicio dentro
    del docker-compose.yml. Dentro de la red de Docker,
    'db' se convierte en el hostname del contenedor MySQL.

    Returns:
        mysql.connector.connection.MySQLConnection:
        Conexión activa hacia la base de datos.
    """
    return mysql.connector.connect(
        host="db",          # Nombre del servicio MySQL en docker-compose
        user="root",        # Usuario raíz
        password="1234",    # Contraseña del usuario root
        database="testdb"   # Base de datos que queremos usar
    )

# -----------------------------------------------------------
# Ruta principal "/" que muestra todos los registros de la BD
# -----------------------------------------------------------
@app.route("/")
def mostrar_bd():
    """
    Obtiene todos los registros de la tabla 'integrantes'
    y los retorna en formato JSON.

    Si ocurre un error (por ejemplo MySQL no responde),
    devuelve un JSON con la descripción del error.
    """
    try:
        # Conexión a la base de datos
        conn = get_connection()

        # Cursor configurado para retornar diccionarios
        cursor = conn.cursor(dictionary=True)

        # Consulta para obtener todos los registros
        cursor.execute("SELECT * FROM integrantes")

        # Obtener todos los resultados de la consulta
        rows = cursor.fetchall()

        # Cerrar cursor y conexión
        cursor.close()
        conn.close()

        # Retornar los resultados en formato JSON
        return jsonify(rows)

    except Exception as e:
        # Si ocurre un error, lo devolvemos como JSON
        return jsonify({"error": str(e)}), 500


# -----------------------------------------------------------
# Punto de entrada principal de la aplicación Flask
# -----------------------------------------------------------
if __name__ == "__main__":
    """
    Ejecuta la aplicación Flask escuchando en todas las interfaces
    (0.0.0.0) dentro del contenedor Docker y en el puerto 8000.

    En docker-compose el puerto debe estar mapeado como:
    "8000:8000"
    """
    app.run(host="0.0.0.0", port=8000)


# -------------------------------------------------------------
# Versión del formato de Docker Compose que se utilizará.
# La versión 3.9 es compatible con Docker Desktop y Docker CE.
# -------------------------------------------------------------
version: "3.9"

# -------------------------------------------------------------
# Definición de los servicios que compondrán la aplicación:
#   - web : Servicio Flask (Python)
#   - db  : Servicio MySQL (Base de Datos)
# -------------------------------------------------------------
services:

  # -----------------------------------------------------------
  # SERVICIO WEB (Flask)
  # -----------------------------------------------------------
  web:
    # Construye la imagen usando el Dockerfile dentro de /app
    build: ./app

    # Nombre del contenedor para facilitar comandos como:
    # docker logs flask_app
    container_name: flask_app

    # Mapeo de puertos:
    # HOST:CONTENEDOR
    # Permite acceder en http://localhost:8000
    ports:
      - "8000:8000"

    # Este servicio depende de la base de datos.
    # "service_healthy" garantiza que Flask solo arranque
    # cuando MySQL haya pasado el healthcheck.
    depends_on:
      db:
        condition: service_healthy

    # Variables de entorno internas del contenedor Flask.
    # FLASK_ENV=development activa modo debug (si se usa).
    environment:
      - FLASK_ENV=development

  # -----------------------------------------------------------
  # SERVICIO DE BASE DE DATOS (MySQL 8.0)
  # -----------------------------------------------------------
  db:
    # Imagen oficial de MySQL
    image: mysql:8.0

    # Nombre del contenedor para administración
    container_name: mysql_db

    # Reinicia el contenedor automáticamente si falla
    restart: always

    # Variables obligatorias para configurar MySQL
    environment:
      MYSQL_ROOT_PASSWORD: 1234   # Contraseña del usuario root
      MYSQL_DATABASE: testdb      # Base de datos inicial

    # ---------------------------------------------------------
    # Montaje de volúmenes:
    #
    # 1. init.sql --> docker-entrypoint-initdb.d/
    #    Esto permite ejecutar automáticamente el script SQL
    #    al inicializar la base de datos por primera vez.
    #
    # 2. mysql_data --> /var/lib/mysql
    #    Volumen persistente donde MySQL guarda la data real.
    # ---------------------------------------------------------
    volumes:
      - ./db/init.sql:/docker-entrypoint-initdb.d/init.sql
      - mysql_data:/var/lib/mysql

    # ---------------------------------------------------------
    # HEALTHCHECK
    # Verifica cada cierto tiempo que MySQL esté funcionando.
    # Flask NO arranca hasta que MySQL esté 100% disponible.
    # ---------------------------------------------------------
    healthcheck:
      # Comando que se ejecuta para verificar que MySQL responde
      test: ["CMD", "mysqladmin", "ping", "-h", "localhost", "-p1234"]
      interval: 5s     # Cada cuánto se ejecuta el chequeo
      timeout: 3s      # Tiempo máximo antes de marcar fallo
      retries: 10      # Número de intentos antes de declarar unhealthy

# -------------------------------------------------------------
# Volúmenes persistentes del proyecto
# mysql_data → Guarda la data de MySQL de forma permanente.
# Incluso si borras contenedores, los datos permanecen.
# -------------------------------------------------------------
volumes:
  mysql_data:
