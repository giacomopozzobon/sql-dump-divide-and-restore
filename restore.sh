#!/bin/bash

# -------------------------------------------------------------
# Script: restore_dump.sh
# Purpose:
#   Split a large MySQL dump into per-table SQL files and optionally import
#   them into a Dockerized MySQL database.
#
# Usage:
#   ./restore_dump.sh /path/to/dump.sql [divide] [import|import-selection] [files...]
#
# Examples:
#   ./restore_dump.sh ~/Desktop/db/my_dump.sql divide
#   ./restore_dump.sh ~/Desktop/db/my_dump.sql divide import
#   ./restore_dump.sh ~/Desktop/db/my_dump.sql no import
#   ./restore_dump.sh ~/Desktop/db/my_dump.sql no import-selection table1.sql table2.sql
#
# Notes:
#   - Dump must contain single-row INSERT statements
#   - Make the script executable with: chmod +x restore_dump.sh
# -------------------------------------------------------------

# --- DATABASE CONFIGURATION ---
CONTAINER_NAME="mysql-container"
MYSQL_USER="root"
MYSQL_PWD="example"
DB_NAME="my_database"
SQL_DIR="$HOME/Desktop/db/sql_tables"
LOG_FILE="$SQL_DIR/import_errors.log"

# --- PARAMETERS ---
DUMP_FILE="$1"
DIVIDE_FLAG="$2"
IMPORT_FLAG="$3"
shift 3
SELECTION_FILES=("$@")

# --- CHECK PARAMETERS ---
if [[ -z "$DUMP_FILE" ]]; then
    echo "ERROR: You must specify the SQL dump file as the first argument."
    exit 1
fi

if [[ ! -f "$DUMP_FILE" ]]; then
    echo "ERROR: File '$DUMP_FILE' not found."
    exit 1
fi

# --- DEFAULT VALUES ---
DIVIDE_FLAG="${DIVIDE_FLAG:-no}"
IMPORT_FLAG="${IMPORT_FLAG:-no}"

# --- INITIAL INFO ---
echo "---------------------------------------------------------"
echo "Script: restore_dump.sh"
echo "Function: split SQL dump by table and optionally import"
echo "Dump file: $DUMP_FILE"
echo "Output folder: $SQL_DIR"
echo "Target DB: $DB_NAME (container: $CONTAINER_NAME)"
echo "Split dump: $DIVIDE_FLAG"
echo "Import mode: $IMPORT_FLAG"
echo "---------------------------------------------------------"
echo ""

# # --- SINGLE TABLE EXTRACTION (manual use only) ---
# # Uncomment and adjust table name if needed
# if [[ "$DIVIDE_FLAG" == "divide" ]]; then
#     rm -rf "$SQL_DIR"
#     mkdir -p "$SQL_DIR"
#     echo "Extracting only table 'example_table'..."
#
#     awk '
#       BEGIN { writing=0 }
#       /^CREATE TABLE `example_table`/ { writing=1; print "DROP TABLE IF EXISTS `example_table`;"; print; next }
#       writing==1 {
#           print
#           if ($0=="BEGIN;") writing=2
#           next
#       }
#       writing==2 {
#           if ($0=="COMMIT;") writing=0
#           else if ($0 ~ /^INSERT INTO `example_table`/) print
#       }
#     ' "$DUMP_FILE" > "$SQL_DIR/example_table.sql"
#
#     echo "Table file created in $SQL_DIR."
# else
#     echo "Skipping dump division — using existing SQL files."
# fi


# --- SPLIT FULL DUMP INTO TABLE FILES ---
if [[ "$DIVIDE_FLAG" == "divide" ]]; then
    rm -rf "$SQL_DIR"
    mkdir -p "$SQL_DIR"
    echo "Splitting dump into separate table files..."

    current_file=""
    writing_create=0
    writing_inserts=0

    while IFS= read -r line; do
        # Detect start of a new table
        if [[ $line =~ ^CREATE\ TABLE\ \`([^\`]*)\` ]]; then
            table_name="${BASH_REMATCH[1]}"
            current_file="$SQL_DIR/${table_name}.sql"

            echo "Creating file for table: $table_name"
            echo "DROP TABLE IF EXISTS \`${table_name}\`;" > "$current_file"
            echo "$line" >> "$current_file"

            writing_create=1
            writing_inserts=0
            continue
        fi

        # Write CREATE TABLE block
        if [[ $writing_create -eq 1 ]]; then
            if [[ "$line" == "BEGIN;" ]]; then
                writing_create=0
                writing_inserts=1
                continue
            fi
            echo "$line" >> "$current_file"
            continue
        fi

        # Write INSERT INTO statements until COMMIT;
        if [[ $writing_inserts -eq 1 ]]; then
            if [[ "$line" == "COMMIT;" ]]; then
                writing_inserts=0
                continue
            fi
            if [[ "$line" =~ ^INSERT\ INTO\ \`$table_name\` ]]; then
                echo "$line" >> "$current_file"
            fi
        fi
    done < "$DUMP_FILE"

    echo "Split completed — files saved in $SQL_DIR."
else
    echo "Skipping dump split — using existing SQL files."
fi


# --- IMPORT TABLE FILES INTO MYSQL (optional) ---
if [[ "$IMPORT_FLAG" == "import" || "$IMPORT_FLAG" == "import-selection" ]]; then
    echo "Importing tables into $DB_NAME..."
    > "$LOG_FILE"

    if [[ "$IMPORT_FLAG" == "import" ]]; then
        FILES_TO_IMPORT=("$SQL_DIR"/*.sql)
    else
        if [[ ${#SELECTION_FILES[@]} -eq 0 ]]; then
            echo "Error: You must specify at least one file after 'import-selection'."
            exit 1
        fi
        FILES_TO_IMPORT=()
        for f in "${SELECTION_FILES[@]}"; do
            FILES_TO_IMPORT+=("$SQL_DIR/$f")
        done
    fi

    for f in "${FILES_TO_IMPORT[@]}"; do
        FILENAME=$(basename "$f")
        echo "Importing $FILENAME..."

        docker exec -i "$CONTAINER_NAME" sh -c \
            "MYSQL_PWD=$MYSQL_PWD mysql -u$MYSQL_USER $DB_NAME --force -e \
             \"SET FOREIGN_KEY_CHECKS=0; SOURCE /dev/stdin; SET FOREIGN_KEY_CHECKS=1;\"" \
             < "$f" 2> >(grep -v 'Using a password' | sed "s|^|$FILENAME: |" >> "$LOG_FILE")

        if [ $? -ne 0 ]; then
            echo "Error importing $FILENAME — see $LOG_FILE for details."
        fi
    done

    echo "Import completed. Errors logged in $LOG_FILE (if any)."
else
    echo "Import skipped. SQL files are ready in $SQL_DIR."
fi

echo ""
