# Online Shop Database — MySQL

A relational database project for an online shop using synthetic sample data. The project demonstrates database design, constraints, joins, aggregation, views, indexes, triggers, transactions and business analytics.

Tested using MySQL Server 8.4.0 on macOS, with command-line execution and graphical SQL editor verification.

## Database design

The core schema contains 10 tables: `customer`, `address`, `category`, `supplier`, `product`, `orders`, `order_item`, `payment`, `review` and `inventory_log`. It includes eight explicit indexes, two triggers and three views. The test script also creates a `test_results` table. The triggers enforce stock availability, update order totals when items are inserted and restore stock on cancellation.

![Entity relationship diagram](docs/er_diagram.png)

## Repository structure

| Path | Purpose |
|---|---|
| `sql/01_create_tables.sql` | Schema, constraints, indexes, triggers and views |
| `sql/02_insert_data.sql` | Synthetic sample data |
| `sql/03_queries.sql` | Twelve analytical queries, including joins, grouping, subqueries, CTEs and window functions |
| `sql/04_changes_and_tests.sql` | CRUD operations, transactions and ten negative tests |
| `sql/05_index_evidence.sql` | Optional index benchmark; not executed in the final local run |
| `sql/06_verification.sql` | Order totals, stock logs and revenue consistency checks |
| `docs/` | ER diagram and its source |
| `output/` | Supplied reference outputs and CSV files, not fresh local execution evidence |
| `local_output/` | Local execution log |
| `Screenshots/` | Graphical editor verification evidence |
| `run_project.sh` | Automated execution script |

The final report and demonstration video link are submitted separately through the university portal.

## How to run

### Recommended: MySQL command-line client

Requirements: a running MySQL server on `127.0.0.1:3306`, a MySQL command-line client, Bash and root credentials for the local server. The runner defaults to the Anaconda MySQL client on macOS and falls back to `mysql` on PATH. Set `MYSQL_BIN` if another client path is required.

**Warning:** File 01 drops and recreates the `shop` database. Back up any existing data before running the project.

1. Download or clone the repository.
2. Open Terminal in the project directory and run:

   ```bash
   bash run_project.sh
   ```

3. Type `RESET SHOP` only if the existing database can safely be replaced.
4. Answer `N` to skip the optional index benchmark and enter the local MySQL root password when prompted.
5. Review `local_output/run.log`. Refresh the `shop` schema in your graphical editor to inspect the results.

The runner executes scripts 01, 02, 03, 04 and 06 in that order. It stops on SQL errors and does not store the database password.

### Alternative: MySQL Workbench or graphical SQL editor

Open a local MySQL connection, then open and execute scripts 01, 02, 03, 04 and 06 in sequence. Use the editor's Run Script command for complete scripts and Run Current Statement for individual queries. File 05 is optional and requires MySQL 8.0.18 or newer for `EXPLAIN ANALYZE`.

The graphical editor encountered parsing issues with compound statements and `DELIMITER` directives during development. Complete uninterrupted graphical execution has not been verified. The command-line runner was successfully executed and is the recommended reproduction method.

## Final verification

| Check | Observed result |
|---|---:|
| Negative tests | 10 REFUSED (expected) |
| Incorrect order totals | 0 |
| Incorrect stock logs | 0 |
| Revenue by product | 6291.49 |
| Revenue by order | 6291.49 |

Analytical outputs from script 03 represent the initial dataset, before the changes in script 04. Final verification reflects the modified database. The optional performance benchmark was not performed in the final local execution.

## Scope and limitations

The data is synthetic and the project is intended for educational demonstration. The supplied schema does not maintain stock and totals for arbitrary order-item updates/deletions or reopening cancelled orders. Those workflows are outside the demonstrated scope. The project is not intended as a production-ready e-commerce system.
