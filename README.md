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
./restore_dump.sh /path/to/dump.sql [divide] [import|import-selection] [files...]
