# SQL Dump Divide and Restore

A lightweight Bash utility to **split a large MySQL dump into single-table SQL files** and optionally **import them into a Dockerized MySQL database**.

---

## 🚀 Features
- Split a full SQL dump into one file per table
- Import the generated SQL files directly into a Docker container
- Optionally import only selected tables
- Log all import errors for debugging
- Simple parameter-based control for different modes
- Includes a commented block for extracting a single table (for edge cases)

---

## 🧩 Requirements
- Docker (running a MySQL container)
- Bash shell (macOS / Linux)
- MySQL client inside the Docker container

---

## 🧠 Usage

```bash
./restore.sh /path/to/dump.sql [divide] [import|import-selection] [files...]
```

## Examples
```bash
Split dump only
./restore_dump.sh ~/db/dump.sql divide

Split and import all tables
./restore_dump.sh ~/db/dump.sql divide import

Import all existing .sql files
./restore_dump.sh ~/db/dump.sql no import

Import only specific tables
./restore_dump.sh ~/db/dump.sql no import-selection table1.sql table2.sql
```
---

## ⚙️ Configuration
Edit these variables at the top of the script if needed:

```bash
CONTAINER_NAME="mysql-container"
MYSQL_USER="root"
MYSQL_PWD="example"
DB_NAME="my_database"
SQL_DIR="$HOME/Desktop/db/sql_tables"
LOG_FILE="$SQL_DIR/import_errors.log"
```

---

## 🧾 Output
- Each table will be exported into its own .sql file inside $SQL_DIR
- Import errors (if any) are written to import_errors.log

--

## 📌 Notes
- Your dump must use single-row INSERT statements (INSERT INTO ... VALUES (...);)
- If a table fails during import (e.g., due to invalid dates), fix the SQL file and re-run only that one.
- A commented block is included for single-table extraction (useful for recovery cases).

--

Bye
