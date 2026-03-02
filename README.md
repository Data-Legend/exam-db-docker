# ExamsSystem

**Dockerized SQL Server deployment for the Examination System database.**  
One command brings up a fully initialized database — ready for development, exploration, and integration with external SQL tools.

---

## Contents

- [About](#about)
- [Key Features](#key-features)
- [Requirements](#requirements)
- [Getting Started](#getting-started)
- [System Architecture](#system-architecture)
- [Data Persistence](#data-persistence)
- [Client Connectivity](#client-connectivity)
- [Health Check](#health-check)
- [Schema Reference](#schema-reference)
  - [Entity-Relationship Diagram](#entity-relationship-diagram)
  - [Relational Mapping](#relational-mapping)
  - [Database Object Inventory](#database-object-inventory)
  - [Filegroup Layout](#filegroup-layout)
  - [Column Distribution](#column-distribution)
- [Query Catalog and Sample Outputs](#query-catalog-and-sample-outputs)
- [Project Structure](#project-structure)
- [Troubleshooting](#troubleshooting)

---

## About

This project wraps the `ExamsSystem` database (a full online-examination platform schema with tables, views, stored procedures, triggers, and constraints) inside a Docker Compose service. The container automatically imports the database from a `.bacpac` backup on first run, and safely skips the import on subsequent runs when the database already exists.

**Who is this for?**

- Developers who need a local copy of the Examination System database.
- Database learners exploring a real-world relational schema.
- Teams that want a reproducible, one-command database environment.

---

## Key Features

| Feature | Description |
| :--- | :--- |
| One-command startup | `docker compose up --build` — no manual SQL setup required |
| Idempotent import | Re-runs detect an existing database and skip the `.bacpac` import |
| Persistent storage | A Docker named volume (`sqlserver_vol`) keeps data across container restarts |
| Readiness gate | The startup script waits (with timeout) until SQL Server accepts connections |
| Health signal | Automatic table-count check printed to container logs after startup |
| External connectivity | Host port mapping lets VS Code, SSMS, or Azure Data Studio connect directly |

---

## Requirements

- **Docker** and **Docker Compose** installed and running.
- A free host port (default `14330`; configurable via `.env`).
- The included backup file `backups/ExamsSystem.bacpac` (already in the repository).

---

## Getting Started

**1. Configure environment variables**

Create a `.env` file in the project root (next to `docker-compose.yaml`):

```env
SA_PASSWORD=YourStrongPasswordHere_123
HOST_SQL_PORT=14330
```

> `SA_PASSWORD` must meet SQL Server complexity requirements (min 8 chars, uppercase + lowercase + digit/symbol).

**2. Build and start**

```bash
docker compose up --build
```

**3. Verify in the logs**

On first run you will see the `.bacpac` being imported. On subsequent runs, the import is skipped:

![Container Ready and DB Status](explore-examsdb/images/systemisready.png)

**4. Connect and query** (see [Connecting to the Database](#connecting-to-the-database) below).

---

## System Architecture

```
docker-compose.yaml          docker compose up --build
        │                            │
        ▼                            ▼
   ┌──────────┐  build   ┌────────────────────┐
   │ .env file │──────────│  dockerfile        │
   │ SA_PASSWORD│         │  SQL Server 2022   │
   │ HOST_SQL_PORT│       │  + sqlpackage      │
   └──────────┘          │  + init script     │
                          │  + ExamsSystem.bacpac│
                          └────────┬───────────┘
                                   │ ENTRYPOINT
                                   ▼
                       ┌──────────────────────┐
                       │ init-and-run.sh       │
                       │  1. Start SQL Server  │
                       │  2. Wait for ready    │
                       │  3. Check if DB exists│
                       │  4. Import if needed  │
                       │  5. Print table count │
                       └──────────────────────┘
```

### Component Overview

| File | Role |
| :--- | :--- |
| `docker-compose.yaml` | Orchestrates the `sqlserver` service; loads `.env`; maps host port to `1433`; mounts named volume `sqlserver_vol` to `/var/opt/mssql` |
| `dockerfile` | Extends `mcr.microsoft.com/mssql/server:2022-latest`; installs `sqlpackage` for `.bacpac` import; copies the startup script and backup |
| `scripts/init-and-run.sh` | Entrypoint — starts SQL Server in the background, polls readiness with a 180 s timeout, conditionally imports the backup, prints health info |
| `backups/ExamsSystem.bacpac` | Portable database backup containing schema + seed data |

---

## Data Persistence

Database files live in a Docker named volume (`sqlserver_vol`), not inside the container filesystem.

| Action | Data effect |
| :--- | :--- |
| `docker compose down` | Stops and removes containers/network. **Volume is preserved.** |
| `docker compose up --build` (after down) | Reuses existing volume; startup script detects the DB and skips import. |
| `docker compose down -v` | **Destructive** — removes `sqlserver_vol`. Next startup reimports the `.bacpac` from scratch. |

Verify the volume exists:

```bash
docker volume ls | grep sqlserver_vol
```

---

## Client Connectivity

### VS Code (mssql Extension)

1. Install the **SQL Server (mssql)** extension.
2. Add a new connection:

   | Setting | Value |
   | :--- | :--- |
   | Server | `localhost,14330` (or your `HOST_SQL_PORT`) |
   | Authentication | SQL Login |
   | User | `sa` |
   | Password | your `SA_PASSWORD` from `.env` |
   | Database | `ExamsSystem` |

3. Run a quick test:

```sql
SELECT TOP 10 * FROM dbo.Branch;
```

![Branches Sample Data](explore-examsdb/images/braches.png)

### Other SQL Clients

Any SQL client (SSMS, Azure Data Studio, DBeaver, etc.) can connect with the same credentials to `localhost,14330`.

---

## Health Check

After startup, confirm the database is healthy:

```sql
SELECT COUNT(*) AS TotalTables
FROM ExamsSystem.INFORMATION_SCHEMA.TABLES
WHERE TABLE_TYPE = 'BASE TABLE';
```

Expected result: **27**.

---

## Schema Reference

### Entity-Relationship Diagram

![ERD](explore-examsdb/images/ERD.jpeg)

### Relational Mapping

![Mapping](explore-examsdb/images/mapping.jpg)

### Database Object Inventory

| Object | Count |
| :--- | ---: |
| Tables | 27 |
| Views | 26 |
| Stored Procedures | 26 |
| Triggers | 8 |
| Check Constraints | 8 |
| Unique Constraints | 2 |

### Filegroup Layout

The database uses workload-based filegroup separation for organized physical storage:

| Filegroup | Purpose |
| :--- | :--- |
| `USERDATA_FG` | Core entities — users, branches, departments, tracks |
| `CONTENT_FG` | Educational content — courses, questions, exam definitions |
| `TRANSACTION_FG` | High-frequency activity — exam submissions, answers, results |

### Column Distribution

![Columns Count Per Table](explore-examsdb/images/cols_count_per_table.png)

---

## Query Catalog and Sample Outputs

A comprehensive query file is provided at `explore-examsdb/database-overview-queries/overview.sql`, covering four role-based perspectives and key stored procedures:

### Views by Role

| Role | Examples |
| :--- | :--- |
| **Admin** | System activity summary, database usage statistics, user listings |
| **Manager** | Branches, intakes, student-per-track distributions, performance rankings |
| **Instructor** | Course assignments, exam lists, question banks, exam details |
| **Student** | Available exams, exam results, answer reviews |

### Stored Procedures Examples

| Procedure | Purpose |
| :--- | :--- |
| `sp_ins_viewExam` | Instructor views exam with questions and model answers |
| `sp_std_viewExam` | Student views an active exam |
| `sp_SubmitAnswer` | Student submits an answer during an active exam |
| `sp_FinalExamResult` | Grades all submitted answers for a student/exam pair |
| `sp_CreateRandomExam` | Generates an exam with randomly selected questions |
| `sp_RegisterStudent` | Manager registers a new student in a branch/track/intake |
| `sp_AssignStudentsToExam` | Assigns individual or track-wide students to an exam |

### Output Samples

**Database Usage Statistics**

![Database Usage Statistics](explore-examsdb/images/DatabaseUsageStatistics.png)

**Instructor Exam View**

![Exam Questions Sample](explore-examsdb/images/dataengineeringexam.png)

**Student Performance Ranking**

![Student Ranking Sample](explore-examsdb/images/stdrank.png)

**Query Sample Snapshot**

![Overview Query Sample](explore-examsdb/images/queries_sample.png)

---

## Project Structure

```
.
├── docker-compose.yaml                  # Service orchestration
├── dockerfile                           # SQL Server image build
├── .env                                 # Runtime secrets (not committed)
├── README.md
├── backups/
│   └── ExamsSystem.bacpac               # Database backup for import
├── scripts/
│   └── init-and-run.sh                  # Container entrypoint script
└── explore-examsdb/
    ├── database-manual-sheet/           # Manual reference spreadsheets
    │   ├── Database_Manual.xlsx
    │   ├── Tabels,cols,pks,fkeys,rel.xlsx
    │   └── UserLogin.xlsx
    ├── database-overview-queries/
    │   └── overview.sql                 # Exploration queries by role
    └── images/                          # Screenshots used in this README
```

---

## Troubleshooting

| Issue | Solution |
| :--- | :--- |
| Port `14330` is already in use | Change `HOST_SQL_PORT` in `.env` and run `docker compose up --build` again |
| SQL Server readiness timeout (180 s) | Check `SA_PASSWORD` meets complexity rules; inspect logs with `docker compose logs` |
| Need a clean slate | Run `docker compose down -v` to destroy the volume, then rebuild |
| Import succeeds but queries fail | Verify you are connected to the `ExamsSystem` database, not `master` |

**Additional notes:**

- Keep `.env` private — add it to `.gitignore` and never commit real credentials.
- The database manual spreadsheets in `explore-examsdb/database-manual-sheet/` provide additional offline reference for table structures, column details, primary/foreign keys, and user logins.
