-- ============================================================================
-- Project: Integrated School Management Information System (SMIS)
-- File: 01_schema.sql
-- Description: Normalized BCNF Relational Schema & Constraints (MySQL 8.0+)
-- ============================================================================

DROP DATABASE IF EXISTS smis_db;
CREATE DATABASE smis_db
    CHARACTER SET utf8mb4
    COLLATE utf8mb4_unicode_ci;

USE smis_db;

-- 1. Department Table
CREATE TABLE Department (
    dept_code        VARCHAR(10)  PRIMARY KEY,
    dept_name        VARCHAR(100) UNIQUE NOT NULL,
    office_location  VARCHAR(100),
    established_year INT,
    manager_id       VARCHAR(10)  UNIQUE,
    manager_app_date DATE
);

-- 2. Teacher Table
CREATE TABLE Teacher (
    teacher_id     VARCHAR(10)  PRIMARY KEY,
    first_name     VARCHAR(50)  NOT NULL,
    last_name      VARCHAR(50)  NOT NULL,
    qualification  VARCHAR(100),
    specialization VARCHAR(100),
    hire_date      DATE         NOT NULL,
    phone          VARCHAR(15),
    email          VARCHAR(100) UNIQUE NOT NULL,
    dept_code      VARCHAR(10)  NOT NULL,
    CONSTRAINT fk_teacher_dept
        FOREIGN KEY (dept_code) REFERENCES Department(dept_code)
        ON UPDATE CASCADE
        ON DELETE RESTRICT
);

-- Resolve cyclic 1:1 'manages' relationship between Department and Teacher
ALTER TABLE Department
    ADD CONSTRAINT fk_dept_manager
    FOREIGN KEY (manager_id) REFERENCES Teacher(teacher_id)
    ON UPDATE CASCADE
    ON DELETE SET NULL;

-- 3. Student Table
CREATE TABLE Student (
    student_id     VARCHAR(10)  PRIMARY KEY,
    first_name     VARCHAR(50)  NOT NULL,
    last_name      VARCHAR(50)  NOT NULL,
    date_of_birth  DATE         NOT NULL,
    gender         VARCHAR(10),
    street_address VARCHAR(150),
    city           VARCHAR(50),
    postal_code    VARCHAR(15),
    primary_phone  VARCHAR(15),
    email          VARCHAR(100) UNIQUE NOT NULL,
    admission_date DATE         NOT NULL,
    status         VARCHAR(20)  NOT NULL DEFAULT 'Active',
    CONSTRAINT chk_student_status
        CHECK (status IN ('Active', 'Suspended', 'Graduated', 'Withdrawn'))
);

-- 4. Guardian Table (Weak Entity dependent on Student)
CREATE TABLE Guardian (
    student_id        VARCHAR(10)  NOT NULL,
    guardian_id       VARCHAR(10)  NOT NULL,
    guardian_name     VARCHAR(100) NOT NULL,
    relationship_type VARCHAR(50),
    contact_phone     VARCHAR(15)  NOT NULL,
    occupation        VARCHAR(50),
    PRIMARY KEY (student_id, guardian_id),
    CONSTRAINT fk_guardian_student
        FOREIGN KEY (student_id) REFERENCES Student(student_id)
        ON UPDATE CASCADE
        ON DELETE CASCADE
);

-- 5. Course Table
CREATE TABLE Course (
    course_code  VARCHAR(10)  PRIMARY KEY,
    course_title VARCHAR(100) NOT NULL,
    credit_hours INT          NOT NULL,
    description  TEXT,
    grade_level  VARCHAR(20),
    dept_code    VARCHAR(10)  NOT NULL,
    CONSTRAINT chk_course_credits
        CHECK (credit_hours > 0),
    CONSTRAINT fk_course_dept
        FOREIGN KEY (dept_code) REFERENCES Department(dept_code)
        ON UPDATE CASCADE
        ON DELETE RESTRICT
);

-- 6. Classroom Table
CREATE TABLE Classroom (
    room_number      VARCHAR(10) PRIMARY KEY,
    building_name    VARCHAR(50) NOT NULL,
    seating_capacity INT         NOT NULL,
    has_projector    BOOLEAN     NOT NULL DEFAULT FALSE,
    CONSTRAINT chk_classroom_capacity
        CHECK (seating_capacity > 0)
);

-- 7. Section Table
CREATE TABLE Section (
    section_id    VARCHAR(10) PRIMARY KEY,
    course_code   VARCHAR(10) NOT NULL,
    teacher_id    VARCHAR(10) NOT NULL,
    room_number   VARCHAR(10),
    time_slot     VARCHAR(50),
    term_name     VARCHAR(50) NOT NULL,
    academic_year VARCHAR(10) NOT NULL,
    max_capacity  INT         NOT NULL DEFAULT 60,
    CONSTRAINT chk_section_capacity
        CHECK (max_capacity > 0),
    CONSTRAINT fk_section_course
        FOREIGN KEY (course_code) REFERENCES Course(course_code)
        ON UPDATE CASCADE
        ON DELETE RESTRICT,
    CONSTRAINT fk_section_teacher
        FOREIGN KEY (teacher_id) REFERENCES Teacher(teacher_id)
        ON UPDATE CASCADE
        ON DELETE RESTRICT,
    CONSTRAINT fk_section_classroom
        FOREIGN KEY (room_number) REFERENCES Classroom(room_number)
        ON UPDATE CASCADE
        ON DELETE SET NULL
);

-- 8. Student_Section Table (Junction for M:N enrolls_in)
CREATE TABLE Student_Section (
    student_id    VARCHAR(10)  NOT NULL,
    section_id    VARCHAR(10)  NOT NULL,
    midterm_score DECIMAL(5,2),
    final_score   DECIMAL(5,2),
    letter_grade  VARCHAR(2),
    PRIMARY KEY (student_id, section_id),
    CONSTRAINT chk_midterm_score
        CHECK (midterm_score IS NULL OR midterm_score >= 0),
    CONSTRAINT chk_final_score
        CHECK (final_score IS NULL OR final_score >= 0),
    CONSTRAINT fk_stusec_student
        FOREIGN KEY (student_id) REFERENCES Student(student_id)
        ON UPDATE CASCADE
        ON DELETE CASCADE,
    CONSTRAINT fk_stusec_section
        FOREIGN KEY (section_id) REFERENCES Section(section_id)
        ON UPDATE CASCADE
        ON DELETE CASCADE
);

-- 9. Attendance Table
CREATE TABLE Attendance (
    attendance_id     VARCHAR(15)  PRIMARY KEY,
    section_id        VARCHAR(10)  NOT NULL,
    student_id        VARCHAR(10)  NOT NULL,
    session_date      DATE         NOT NULL,
    attendance_status VARCHAR(20)  NOT NULL,
    remarks           VARCHAR(100),
    CONSTRAINT chk_attendance_status
        CHECK (attendance_status IN ('Present', 'Absent', 'Late', 'Excused')),
    CONSTRAINT fk_attendance_section
        FOREIGN KEY (section_id) REFERENCES Section(section_id)
        ON UPDATE CASCADE
        ON DELETE CASCADE,
    CONSTRAINT fk_attendance_student
        FOREIGN KEY (student_id) REFERENCES Student(student_id)
        ON UPDATE CASCADE
        ON DELETE CASCADE
);

-- 10. Examination Table
CREATE TABLE Examination (
    exam_id       VARCHAR(10)  PRIMARY KEY,
    course_code   VARCHAR(10)  NOT NULL,
    exam_name     VARCHAR(100) NOT NULL,
    exam_date     DATE         NOT NULL,
    total_marks   DECIMAL(6,2) NOT NULL,
    weightage_pct DECIMAL(5,2) NOT NULL,
    CONSTRAINT chk_exam_total_marks
        CHECK (total_marks > 0),
    CONSTRAINT chk_exam_weightage
        CHECK (weightage_pct > 0 AND weightage_pct <= 100),
    CONSTRAINT fk_exam_course
        FOREIGN KEY (course_code) REFERENCES Course(course_code)
        ON UPDATE CASCADE
        ON DELETE CASCADE
);

-- 11. Student_Exam Table (Junction for M:N assessed_via)
CREATE TABLE Student_Exam (
    student_id     VARCHAR(10)  NOT NULL,
    exam_id        VARCHAR(10)  NOT NULL,
    marks_obtained DECIMAL(6,2) NOT NULL,
    eval_remarks   VARCHAR(255),
    PRIMARY KEY (student_id, exam_id),
    CONSTRAINT chk_marks_non_negative
        CHECK (marks_obtained >= 0),
    CONSTRAINT fk_stuexam_student
        FOREIGN KEY (student_id) REFERENCES Student(student_id)
        ON UPDATE CASCADE
        ON DELETE CASCADE,
    CONSTRAINT fk_stuexam_exam
        FOREIGN KEY (exam_id) REFERENCES Examination(exam_id)
        ON UPDATE CASCADE
        ON DELETE CASCADE
);

-- 12. FeeStructure Table
CREATE TABLE FeeStructure (
    fee_structure_id VARCHAR(10)   PRIMARY KEY,
    fee_category     VARCHAR(50)   NOT NULL,
    amount           DECIMAL(10,2) NOT NULL,
    due_date         DATE          NOT NULL,
    CONSTRAINT chk_fee_amount
        CHECK (amount >= 0)
);

-- 13. Student_Fee Table (Junction for M:N incurs)
CREATE TABLE Student_Fee (
    student_id       VARCHAR(10)   NOT NULL,
    fee_structure_id VARCHAR(10)   NOT NULL,
    discount_applied DECIMAL(10,2) NOT NULL DEFAULT 0.00,
    net_payable      DECIMAL(10,2) NOT NULL,
    PRIMARY KEY (student_id, fee_structure_id),
    CONSTRAINT chk_discount_non_negative
        CHECK (discount_applied >= 0),
    CONSTRAINT chk_net_payable_non_negative
        CHECK (net_payable >= 0),
    CONSTRAINT fk_stufee_student
        FOREIGN KEY (student_id) REFERENCES Student(student_id)
        ON UPDATE CASCADE
        ON DELETE CASCADE,
    CONSTRAINT fk_stufee_structure
        FOREIGN KEY (fee_structure_id) REFERENCES FeeStructure(fee_structure_id)
        ON UPDATE CASCADE
        ON DELETE RESTRICT
);

-- 14. Payment Table
CREATE TABLE Payment (
    receipt_no      VARCHAR(15)   PRIMARY KEY,
    student_id      VARCHAR(10)   NOT NULL,
    payment_date    DATE          NOT NULL,
    amount_paid     DECIMAL(10,2) NOT NULL,
    payment_method  VARCHAR(20)   NOT NULL,
    trans_reference VARCHAR(100),
    CONSTRAINT chk_payment_amount
        CHECK (amount_paid > 0),
    CONSTRAINT chk_payment_method
        CHECK (payment_method IN ('Cash', 'Bank Transfer', 'Credit Card', 'UPI')),
    CONSTRAINT fk_payment_student
        FOREIGN KEY (student_id) REFERENCES Student(student_id)
        ON UPDATE CASCADE
        ON DELETE CASCADE
);

-- 15. Supporting Audit Table for Department Manager Changes (Phase 4)
CREATE TABLE Dept_Manager_Audit (
    audit_id       INT AUTO_INCREMENT PRIMARY KEY,
    dept_code      VARCHAR(10) NOT NULL,
    old_manager_id VARCHAR(10),
    new_manager_id VARCHAR(10),
    changed_on     DATETIME DEFAULT CURRENT_TIMESTAMP
);
