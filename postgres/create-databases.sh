#!/usr/bin/env bash
# One database and one user per app. Neither app can open the other's database.
set -euo pipefail

create_database() {
  psql -v ON_ERROR_STOP=1 -U postgres -v name="$1" -v password="$2" <<'SQL'
CREATE USER :"name" PASSWORD :'password';
CREATE DATABASE :"name" OWNER :"name";
REVOKE CONNECT ON DATABASE :"name" FROM PUBLIC;
SQL
}

create_database onceonly "$ONCEONLY_DB_PASSWORD"
create_database evenodds "$EVENODDS_DB_PASSWORD"
