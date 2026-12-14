-- ============================================================================
-- Project: Integrated School Management Information System (SMIS)
-- File: 04_queries_and_tests.sql
-- Description: Relational JOIN Queries & Stored Program Execution Tests
-- ============================================================================

USE smis_db;

-- ----------------------------------------------------------------------------
-- 1. Phase 3 Relational JOIN Query: Student Academic Records
-- ----------------------------------------------------------------------------
SELECT st.first_name, st.last_name, c.course_title, ss.letter_grade
FROM Student st
JOIN Student_Section ss ON st.student_id = ss.student_id
JOIN Section s          ON ss.section_id = s.section_id
JOIN Course c           ON s.course_code = c.course_code
WHERE st.student_id = 'S101';

-- ----------------------------------------------------------------------------
-- 2. Test Cursor 1: Compute Section Grades
-- ----------------------------------------------------------------------------
CALL sp_ComputeSectionGrades('SEC-A1');

SELECT student_id, section_id, midterm_score, final_score, letter_grade
FROM Student_Section
WHERE section_id = 'SEC-A1';

-- ----------------------------------------------------------------------------
-- 3. Test Cursor 2: Generate Fee Defaulter Report
-- ----------------------------------------------------------------------------
CALL sp_GenerateFeeDefaulterReport();

-- ----------------------------------------------------------------------------
-- 4. Test Procedure 1: Enroll Student in Section (Duplicate & Valid Cases)
-- ----------------------------------------------------------------------------
-- Duplicate enrollment attempt (Expected: Enrollment Failed message)
CALL sp_EnrollStudentInSection('S101', 'SEC-A1', @enroll_msg_dup);
SELECT @enroll_msg_dup AS Duplicate_Enrollment_Result;

-- Valid enrollment attempt (Expected: Success message)
CALL sp_EnrollStudentInSection('S101', 'SEC-B1', @enroll_msg_ok);
SELECT @enroll_msg_ok AS Valid_Enrollment_Result;

-- ----------------------------------------------------------------------------
-- 5. Test Procedure 2: Process Student Payment
-- ----------------------------------------------------------------------------
CALL sp_ProcessStudentPayment('RCPT-2026-001', 'S101', 5000.00, 'UPI', 'UPI99887766', @rem_bal);
SELECT @rem_bal AS Remaining_Balance;

-- ----------------------------------------------------------------------------
-- 6. Test Function 1: Get Student Attendance Percentage
-- ----------------------------------------------------------------------------
SELECT
    student_id,
    section_id,
    fn_GetStudentAttendancePct(student_id, section_id) AS Attendance_Pct
FROM Student_Section
WHERE student_id = 'S101';

-- ----------------------------------------------------------------------------
-- 7. Test Function 2: Calculate Net Payable Fee
-- ----------------------------------------------------------------------------
SELECT
    fee_structure_id,
    fee_category,
    amount AS Base_Amount,
    fn_CalculateNetPayable(fee_structure_id, 2000.00) AS Net_Payable
FROM FeeStructure
WHERE fee_structure_id = 'FEE-TUI-01';

-- ----------------------------------------------------------------------------
-- 8. Test Trigger 1: Validate Exam Marks (Before Insert on Student_Exam)
-- ----------------------------------------------------------------------------
-- Valid insert (Expected: 1 row affected)
INSERT INTO Student_Exam (student_id, exam_id, marks_obtained, eval_remarks)
VALUES ('S101', 'EXM-01', 92.00, 'Excellent performance');

-- Invalid insert exceeding total_marks = 100.00 (Uncomment to verify ERROR 1644)
-- INSERT INTO Student_Exam (student_id, exam_id, marks_obtained, eval_remarks)
-- VALUES ('S101', 'EXM-01', 115.00, 'Typo in entry');

-- ----------------------------------------------------------------------------
-- 9. Test Trigger 2: Audit Department Manager Update
-- ----------------------------------------------------------------------------
UPDATE Department
SET manager_id = 'T002', manager_app_date = '2026-08-01'
WHERE dept_code = 'CS';

SELECT * FROM Dept_Manager_Audit;
