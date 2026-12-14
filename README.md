# Integrated School Management Information System (SMIS)

A complete **Boyce-Codd Normal Form (BCNF)** relational database and active MySQL stored-program implementation for automating school academic, attendance, examination, and fee management workflows.

## Architecture Overview

- **Normalized Schema (`01_schema.sql`)**: 14 BCNF relational tables (`Department`, `Teacher`, `Student`, `Guardian`, `Course`, `Classroom`, `Section`, `Student_Section`, `Attendance`, `Examination`, `Student_Exam`, `FeeStructure`, `Student_Fee`, `Payment`) plus `Dept_Manager_Audit`, complete with primary keys, foreign keys, weak-entity cascade deletes, and domain `CHECK` constraints.
- **Seed Data (`02_seed_data.sql`)**: Sample records ordered by referential integrity dependencies.
- **Stored Programs (`03_stored_programs.sql`)**:
  - **Cursors**: `sp_ComputeSectionGrades`, `sp_GenerateFeeDefaulterReport`
  - **Stored Procedures**: `sp_EnrollStudentInSection`, `sp_ProcessStudentPayment`
  - **User-Defined Functions**: `fn_GetStudentAttendancePct`, `fn_CalculateNetPayable`
  - **Triggers**: `trg_ValidateExamMarks`, `trg_AuditDeptManagerUpdate`
- **Verification Suite (`04_queries_and_tests.sql`)**: Relational `JOIN` queries and test cases for all eight stored programs.

## Setup & Execution (MySQL 8.0+)

Run the scripts sequentially from your MySQL client:

```bash
mysql -u root -p < sql/01_schema.sql
mysql -u root -p < sql/02_seed_data.sql
mysql -u root -p < sql/03_stored_programs.sql
mysql -u root -p < sql/04_queries_and_tests.sql
