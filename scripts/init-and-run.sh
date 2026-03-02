#!/usr/bin/env bash

# This script: Starts SQL Server, waits until it is ready, then imports ExamsSystem backup only if the db it does not exist.

set -eu # -e: exit on first error, -u: fail on unset variables.

#We have to start the sqlserver manually in this script because we changed entrypoint of the base image.
/opt/mssql/bin/sqlservr & # Run SQL Server in background with '&' so the script can continue.
SQLSERVR_PID=$! #save pid of the last bg process (sqlserver)

# Microsoft changed the tools path in 2022 version so try tools18 first, if not executable then use older tools path.
SQLCMD_BIN="/opt/mssql-tools18/bin/sqlcmd"
if [ ! -x "$SQLCMD_BIN" ]; then
  SQLCMD_BIN="/opt/mssql-tools/bin/sqlcmd"
fi

# Wait until SQL Server accepts connections by testing basic "SELECT 1" and trying after 2 seconds if this fails.
until "$SQLCMD_BIN" -S localhost -U sa -P "$SA_PASSWORD" -Q "SELECT 1" -C >/dev/null 2>&1; do
  sleep 2 # Retry every 2 seconds until SQL Server is ready + it gets $SA_PASSWORD defined in docker-compose.yaml.
done

# Check whether ExamsSystem database already exists.
DB_EXISTS=$(
  "$SQLCMD_BIN" -S localhost -U sa -P "$SA_PASSWORD" -Q "SET NOCOUNT ON; IF DB_ID(N'ExamsSystem') IS NULL SELECT 0 ELSE SELECT 1;" -h -1 -C \
  | tr -d '[:space:]' # Remove spaces/newlines so the result is just 0 or 1.
)

# Skip import on reruns if database already exists.
if [ "$DB_EXISTS" = "1" ]; then
  echo "ExamsSystem already exists. Skipping bacpac import."
else
  # Import bacpac into a new ExamsSystem database.
  echo "ExamsSystem db not found. Importing /app/ExamsSystem.bacpac ..."
  #The import
  TARGET_CONN_STR="Server=localhost;Database=ExamsSystem;User ID=sa;Password=$SA_PASSWORD;Encrypt=False;TrustServerCertificate=True;"
  /opt/sqlpackage/sqlpackage \
    /Action:Import \
    /SourceFile:/app/ExamsSystem.bacpac \
    /TargetConnectionString:"$TARGET_CONN_STR" \
    /p:Storage=Memory
fi

# Count total tables in ExamsSystem and print a readable message.
TABLE_COUNT=$(
  "$SQLCMD_BIN" -S localhost -U sa -P "$SA_PASSWORD" -Q "SET NOCOUNT ON; IF DB_ID(N'ExamsSystem') IS NULL SELECT -1 ELSE SELECT COUNT(*) FROM ExamsSystem.sys.tables;" -h -1 -C \
  | tr -d '[:space:]'
)

if [ "$TABLE_COUNT" = "-1" ]; then
  echo "ExamsSystem database was not found! Try to restart the service"
else
  echo "The ExamsSystem db has $TABLE_COUNT tables"
  echo "You can use sqlcmd to interact with the db, or connect via VSCode!"
fi

# Keep container running by waiting on SQL Server process.
wait "$SQLSERVR_PID"
