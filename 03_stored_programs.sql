-- ============================================================================
-- Project: Integrated School Management Information System (SMIS)
-- File: 03_stored_programs.sql
-- Description: MySQL Cursors, Stored Procedures, Functions, and Triggers
-- ============================================================================

USE smis_db;

-- Clean up existing routines/triggers if re-running
DROP PROCEDURE IF EXISTS sp_ComputeSectionGrades;
DROP PROCEDURE IF EXISTS sp_GenerateFeeDefaulterReport;
DROP PROCEDURE IF EXISTS sp_EnrollStudentInSection;
DROP PROCEDURE IF EXISTS sp_ProcessStudentPayment;
DROP FUNCTION  IF EXISTS fn_GetStudentAttendancePct;
DROP FUNCTION  IF EXISTS fn_CalculateNetPayable;
DROP TRIGGER   IF EXISTS trg_ValidateExamMarks;
DROP TRIGGER   IF EXISTS trg_AuditDeptManagerUpdate;

DELIMITER //

-- ============================================================================
-- PART A: CURSOR PROGRAMS
-- ============================================================================

-- 1. Cursor Program: Automated Section Grade Computation (40% Midterm + 60% Final)
CREATE PROCEDURE sp_ComputeSectionGrades(IN p_section_id VARCHAR(10))
BEGIN
    DECLARE v_done       INT DEFAULT 0;
    DECLARE v_student_id VARCHAR(10);
    DECLARE v_midterm    DECIMAL(5,2);
    DECLARE v_final      DECIMAL(5,2);
    DECLARE v_weighted   DECIMAL(5,2);
    DECLARE v_grade      VARCHAR(2);

    DECLARE cur_grades CURSOR FOR
        SELECT student_id, midterm_score, final_score
        FROM Student_Section
        WHERE section_id = p_section_id;

    DECLARE CONTINUE HANDLER FOR NOT FOUND SET v_done = 1;

    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        SELECT 'Error occurred while computing section grades. Transaction rolled back.' AS Status_Message;
    END;

    START TRANSACTION;
    OPEN cur_grades;

    grade_loop: LOOP
        FETCH cur_grades INTO v_student_id, v_midterm, v_final;
        IF v_done = 1 THEN
            LEAVE grade_loop;
        END IF;

        IF v_midterm IS NOT NULL AND v_final IS NOT NULL THEN
            SET v_weighted = (v_midterm * 0.40) + (v_final * 0.60);

            IF v_weighted >= 90 THEN
                SET v_grade = 'A';
            ELSEIF v_weighted >= 80 THEN
                SET v_grade = 'B';
            ELSEIF v_weighted >= 70 THEN
                SET v_grade = 'C';
            ELSEIF v_weighted >= 60 THEN
                SET v_grade = 'D';
            ELSE
                SET v_grade = 'F';
            END IF;

            UPDATE Student_Section
            SET letter_grade = v_grade
            WHERE student_id = v_student_id
              AND section_id = p_section_id;
        END IF;
    END LOOP;

    CLOSE cur_grades;
    COMMIT;

    SELECT CONCAT('Grades successfully computed for section ', p_section_id) AS Status_Message;
END //

-- 2. Cursor Program: Pending Fee Defaulter Report Generator
CREATE PROCEDURE sp_GenerateFeeDefaulterReport()
BEGIN
    DECLARE v_done       INT DEFAULT 0;
    DECLARE v_student_id VARCHAR(10);
    DECLARE v_full_name  VARCHAR(105);
    DECLARE v_total_due  DECIMAL(10,2);
    DECLARE v_total_paid DECIMAL(10,2);
    DECLARE v_balance    DECIMAL(10,2);

    DECLARE cur_students CURSOR FOR
        SELECT student_id, CONCAT(first_name, ' ', last_name)
        FROM Student;

    DECLARE CONTINUE HANDLER FOR NOT FOUND SET v_done = 1;

    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        DROP TEMPORARY TABLE IF EXISTS Temp_Defaulters;
        SELECT 'Error generating fee defaulter report.' AS Error_Message;
    END;

    DROP TEMPORARY TABLE IF EXISTS Temp_Defaulters;
    CREATE TEMPORARY TABLE Temp_Defaulters (
        student_id      VARCHAR(10),
        student_name    VARCHAR(105),
        total_payable   DECIMAL(10,2),
        total_paid      DECIMAL(10,2),
        pending_balance DECIMAL(10,2)
    );

    OPEN cur_students;

    student_loop: LOOP
        FETCH cur_students INTO v_student_id, v_full_name;
        IF v_done = 1 THEN
            LEAVE student_loop;
        END IF;

        SELECT COALESCE(SUM(net_payable), 0.00) INTO v_total_due
        FROM Student_Fee
        WHERE student_id = v_student_id;

        SELECT COALESCE(SUM(amount_paid), 0.00) INTO v_total_paid
        FROM Payment
        WHERE student_id = v_student_id;

        SET v_balance = v_total_due - v_total_paid;

        IF v_balance > 0 THEN
            INSERT INTO Temp_Defaulters
            VALUES (v_student_id, v_full_name, v_total_due, v_total_paid, v_balance);
        END IF;
    END LOOP;

    CLOSE cur_students;

    SELECT * FROM Temp_Defaulters ORDER BY pending_balance DESC;
END //

-- ============================================================================
-- PART B: STORED PROCEDURES
-- ============================================================================

-- 3. Stored Procedure: Validated Student Course Section Enrollment
CREATE PROCEDURE sp_EnrollStudentInSection(
    IN  p_student_id VARCHAR(10),
    IN  p_section_id VARCHAR(10),
    OUT p_status_msg VARCHAR(150)
)
BEGIN
    DECLARE v_student_exists INT DEFAULT 0;
    DECLARE v_section_exists INT DEFAULT 0;

    -- Handler for Duplicate Primary Key (Error 1062)
    DECLARE EXIT HANDLER FOR 1062
    BEGIN
        SET p_status_msg = 'Enrollment Failed: Student is already enrolled in this section.';
    END;

    -- General SQL exception handler
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        SET p_status_msg = 'Enrollment Failed: An unexpected database error occurred.';
    END;

    SELECT COUNT(*) INTO v_student_exists FROM Student WHERE student_id = p_student_id;
    SELECT COUNT(*) INTO v_section_exists FROM Section WHERE section_id = p_section_id;

    IF v_student_exists = 0 THEN
        SET p_status_msg = 'Enrollment Failed: Invalid student_id.';
    ELSEIF v_section_exists = 0 THEN
        SET p_status_msg = 'Enrollment Failed: Invalid section_id.';
    ELSE
        INSERT INTO Student_Section (student_id, section_id, midterm_score, final_score, letter_grade)
        VALUES (p_student_id, p_section_id, NULL, NULL, NULL);

        SET p_status_msg = CONCAT('Success: Student ', p_student_id, ' enrolled in ', p_section_id);
    END IF;
END //

-- 4. Stored Procedure: Transactional Fee Payment Processing
CREATE PROCEDURE sp_ProcessStudentPayment(
    IN  p_receipt_no        VARCHAR(15),
    IN  p_student_id        VARCHAR(10),
    IN  p_amount_paid       DECIMAL(10,2),
    IN  p_payment_method    VARCHAR(20),
    IN  p_trans_ref         VARCHAR(100),
    OUT p_remaining_balance DECIMAL(10,2)
)
BEGIN
    DECLARE v_total_payable DECIMAL(10,2) DEFAULT 0.00;
    DECLARE v_total_paid    DECIMAL(10,2) DEFAULT 0.00;

    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        SET p_remaining_balance = -1.00;
        RESIGNAL;
    END;

    IF p_amount_paid <= 0 THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Payment amount must be greater than zero.';
    END IF;

    START TRANSACTION;

    INSERT INTO Payment (receipt_no, student_id, payment_date, amount_paid, payment_method, trans_reference)
    VALUES (p_receipt_no, p_student_id, CURDATE(), p_amount_paid, p_payment_method, p_trans_ref);

    SELECT COALESCE(SUM(net_payable), 0.00) INTO v_total_payable
    FROM Student_Fee
    WHERE student_id = p_student_id;

    SELECT COALESCE(SUM(amount_paid), 0.00) INTO v_total_paid
    FROM Payment
    WHERE student_id = p_student_id;

    SET p_remaining_balance = GREATEST(v_total_payable - v_total_paid, 0.00);

    COMMIT;
END //

-- ============================================================================
-- PART C: USER-DEFINED FUNCTIONS
-- ============================================================================

-- 5. User-Defined Function: Student Attendance Percentage Calculator
CREATE FUNCTION fn_GetStudentAttendancePct(
    p_student_id VARCHAR(10),
    p_section_id VARCHAR(10)
)
RETURNS DECIMAL(5,2)
READS SQL DATA
BEGIN
    DECLARE v_total_sessions   INT DEFAULT 0;
    DECLARE v_present_sessions INT DEFAULT 0;
    DECLARE v_percentage       DECIMAL(5,2) DEFAULT 0.00;

    DECLARE CONTINUE HANDLER FOR NOT FOUND SET v_total_sessions = 0;

    SELECT COUNT(*) INTO v_total_sessions
    FROM Attendance
    WHERE student_id = p_student_id
      AND section_id = p_section_id;

    -- Prevent division-by-zero exception
    IF v_total_sessions = 0 THEN
        RETURN 0.00;
    END IF;

    SELECT COUNT(*) INTO v_present_sessions
    FROM Attendance
    WHERE student_id = p_student_id
      AND section_id = p_section_id
      AND attendance_status IN ('Present', 'Late');

    SET v_percentage = (v_present_sessions / v_total_sessions) * 100;
    RETURN v_percentage;
END //

-- 6. User-Defined Function: Net Fee Payable Calculator with Discount Validation
CREATE FUNCTION fn_CalculateNetPayable(
    p_fee_structure_id VARCHAR(10),
    p_discount         DECIMAL(10,2)
)
RETURNS DECIMAL(10,2)
READS SQL DATA
BEGIN
    DECLARE v_base_amount DECIMAL(10,2) DEFAULT NULL;
    DECLARE v_net_amount  DECIMAL(10,2);

    DECLARE CONTINUE HANDLER FOR NOT FOUND SET v_base_amount = NULL;

    SELECT amount INTO v_base_amount
    FROM FeeStructure
    WHERE fee_structure_id = p_fee_structure_id;

    IF v_base_amount IS NULL THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Invalid fee_structure_id provided.';
    END IF;

    IF p_discount < 0 THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Discount amount cannot be negative.';
    END IF;

    SET v_net_amount = v_base_amount - p_discount;
    IF v_net_amount < 0 THEN
        SET v_net_amount = 0.00;
    END IF;

    RETURN v_net_amount;
END //

-- ============================================================================
-- PART D: TRIGGERS
-- ============================================================================

-- 7. Trigger: Before-Insert Examination Marks Validation
CREATE TRIGGER trg_ValidateExamMarks
BEFORE INSERT ON Student_Exam
FOR EACH ROW
BEGIN
    DECLARE v_max_marks DECIMAL(6,2);

    SELECT total_marks INTO v_max_marks
    FROM Examination
    WHERE exam_id = NEW.exam_id;

    IF NEW.marks_obtained < 0 THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Validation Error: marks_obtained cannot be negative.';
    END IF;

    IF NEW.marks_obtained > v_max_marks THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Validation Error: marks_obtained exceeds total_marks for this exam.';
    END IF;
END //

-- 8. Trigger: Department Head Change Audit & Validation
CREATE TRIGGER trg_AuditDeptManagerUpdate
AFTER UPDATE ON Department
FOR EACH ROW
BEGIN
    IF NOT (OLD.manager_id <=> NEW.manager_id) THEN
        IF NEW.manager_id IS NOT NULL AND NEW.manager_app_date IS NULL THEN
            SIGNAL SQLSTATE '45000'
                SET MESSAGE_TEXT = 'Business Rule Violation: manager_app_date is required when assigning a manager.';
        END IF;

        INSERT INTO Dept_Manager_Audit (dept_code, old_manager_id, new_manager_id, changed_on)
        VALUES (NEW.dept_code, OLD.manager_id, NEW.manager_id, NOW());
    END IF;
END //

DELIMITER ;
