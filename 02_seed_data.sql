-- ============================================================================
-- Project: Integrated School Management Information System (SMIS)
-- File: 02_seed_data.sql
-- Description: Sample Data Population in Referential Dependency Order
-- ============================================================================

USE smis_db;

-- 1. Insert Departments (manager_id initially NULL until Teachers are inserted)
INSERT INTO Department (dept_code, dept_name, office_location, established_year, manager_id, manager_app_date) VALUES
('CS',   'Computer Science', 'Turing Block, Room 101', 2010, NULL, NULL),
('MATH', 'Mathematics',      'Euler Hall, Room 204',   2008, NULL, NULL);

-- 2. Insert Teachers
INSERT INTO Teacher (teacher_id, first_name, last_name, qualification, specialization, hire_date, phone, email, dept_code) VALUES
('T001', 'Alan',      'Turing', 'Ph.D. Computer Science', 'Algorithms & Artificial Intelligence', '2015-01-01', '9876543210', 'alan@smis.edu',      'CS'),
('T002', 'Grace',     'Hopper', 'Ph.D. Computer Science', 'Compilers & Distributed Systems',    '2018-07-15', '9876543211', 'grace@smis.edu',     'CS'),
('T003', 'Leonhard',  'Euler',  'Ph.D. Mathematics',      'Discrete Mathematics & Analysis',    '2012-08-01', '9876543212', 'leonhard@smis.edu',  'MATH');

-- Assign Department Managers (1:1 manages relationship)
UPDATE Department SET manager_id = 'T001', manager_app_date = '2015-01-01' WHERE dept_code = 'CS';
UPDATE Department SET manager_id = 'T003', manager_app_date = '2012-08-01' WHERE dept_code = 'MATH';

-- 3. Insert Students
INSERT INTO Student (student_id, first_name, last_name, date_of_birth, gender, street_address, city, postal_code, primary_phone, email, admission_date, status) VALUES
('S101', 'Ada',     'Lovelace', '2008-12-10', 'Female', '12 Analytical Engine Ave', 'Chandigarh', '160017', '9123456780', 'ada.lovelace@smis.edu',    '2025-07-01', 'Active'),
('S102', 'Charles', 'Babbage',  '2008-12-26', 'Male',   '45 Difference Engine Rd',  'Rajpura',    '140401', '9123456781', 'charles.babbage@smis.edu', '2025-07-01', 'Active'),
('S103', 'Katherine','Johnson', '2009-08-26', 'Female', '88 Orbital Trajectory Ln',   'Amritsar',   '143001', '9123456782', 'katherine.j@smis.edu',     '2025-07-02', 'Active');

-- 4. Insert Guardians (Weak Entity)
INSERT INTO Guardian (student_id, guardian_id, guardian_name, relationship_type, contact_phone, occupation) VALUES
('S101', 'G01', 'Anne Isabella Milbanke', 'Mother', '9123456788', 'Mathematician'),
('S101', 'G02', 'George Gordon Byron',    'Father', '9123456789', 'Author'),
('S102', 'G01', 'Benjamin Babbage',       'Father', '9123456790', 'Banker'),
('S103', 'G01', 'Joshua Coleman',         'Father', '9123456791', 'Farmer');

-- 5. Insert Courses
INSERT INTO Course (course_code, course_title, credit_hours, description, grade_level, dept_code) VALUES
('CS101',   'Introduction to Computing',    4, 'Core programming fundamentals, algorithms, and problem solving.', 'Grade 11', 'CS'),
('CS201',   'Database Management Systems',  4, 'Relational schema design, SQL, BCNF normalization, and triggers.', 'Grade 12', 'CS'),
('MATH101', 'Discrete Mathematics',         3, 'Logic, set theory, combinatorics, and graph structures.',          'Grade 11', 'MATH');

-- 6. Insert Classrooms
INSERT INTO Classroom (room_number, building_name, seating_capacity, has_projector) VALUES
('CR-101', 'Turing Block', 60, TRUE),
('CR-102', 'Turing Block', 45, TRUE),
('CR-201', 'Euler Hall',   50, FALSE);

-- 7. Insert Sections
INSERT INTO Section (section_id, course_code, teacher_id, room_number, time_slot, term_name, academic_year, max_capacity) VALUES
('SEC-A1', 'CS101',   'T001', 'CR-101', 'Mon/Wed 09:00-10:30', 'Fall', '2026-2027', 60),
('SEC-B1', 'CS201',   'T002', 'CR-102', 'Tue/Thu 11:00-12:30', 'Fall', '2026-2027', 45),
('SEC-M1', 'MATH101', 'T003', 'CR-201', 'Fri 10:00-12:00',     'Fall', '2026-2027', 50);

-- 8. Insert Student_Section Enrollments (letter_grade left NULL for sp_ComputeSectionGrades)
INSERT INTO Student_Section (student_id, section_id, midterm_score, final_score, letter_grade) VALUES
('S101', 'SEC-A1', 95.00, 98.50, NULL),
('S102', 'SEC-A1', 82.00, 86.00, NULL),
('S103', 'SEC-B1', 74.00, 78.00, NULL);

-- 9. Insert Attendance Logs (37 Present/Late out of 40 sessions for S101 in SEC-A1 = 92.50%)
INSERT INTO Attendance (attendance_id, section_id, student_id, session_date, attendance_status, remarks) VALUES
('ATT-001', 'SEC-A1', 'S101', '2026-08-03', 'Present', NULL),
('ATT-002', 'SEC-A1', 'S101', '2026-08-05', 'Present', NULL),
('ATT-003', 'SEC-A1', 'S101', '2026-08-10', 'Present', NULL),
('ATT-004', 'SEC-A1', 'S101', '2026-08-12', 'Late',    'Arrived 5 mins late'),
('ATT-005', 'SEC-A1', 'S101', '2026-08-17', 'Present', NULL),
('ATT-006', 'SEC-A1', 'S101', '2026-08-19', 'Present', NULL),
('ATT-007', 'SEC-A1', 'S101', '2026-08-24', 'Present', NULL),
('ATT-008', 'SEC-A1', 'S101', '2026-08-26', 'Absent',  'Medical leave'),
('ATT-009', 'SEC-A1', 'S101', '2026-08-31', 'Present', NULL),
('ATT-010', 'SEC-A1', 'S101', '2026-09-02', 'Present', NULL),
('ATT-011', 'SEC-A1', 'S101', '2026-09-07', 'Present', NULL),
('ATT-012', 'SEC-A1', 'S101', '2026-09-09', 'Present', NULL),
('ATT-013', 'SEC-A1', 'S101', '2026-09-14', 'Present', NULL),
('ATT-014', 'SEC-A1', 'S101', '2026-09-16', 'Present', NULL),
('ATT-015', 'SEC-A1', 'S101', '2026-09-21', 'Present', NULL),
('ATT-016', 'SEC-A1', 'S101', '2026-09-23', 'Present', NULL),
('ATT-017', 'SEC-A1', 'S101', '2026-09-28', 'Absent',  'Family event'),
('ATT-018', 'SEC-A1', 'S101', '2026-09-30', 'Present', NULL),
('ATT-019', 'SEC-A1', 'S101', '2026-10-05', 'Present', NULL),
('ATT-020', 'SEC-A1', 'S101', '2026-10-07', 'Present', NULL),
('ATT-021', 'SEC-A1', 'S101', '2026-10-12', 'Present', NULL),
('ATT-022', 'SEC-A1', 'S101', '2026-10-14', 'Present', NULL),
('ATT-023', 'SEC-A1', 'S101', '2026-10-19', 'Present', NULL),
('ATT-024', 'SEC-A1', 'S101', '2026-10-21', 'Present', NULL),
('ATT-025', 'SEC-A1', 'S101', '2026-10-26', 'Present', NULL),
('ATT-026', 'SEC-A1', 'S101', '2026-10-28', 'Present', NULL),
('ATT-027', 'SEC-A1', 'S101', '2026-11-02', 'Present', NULL),
('ATT-028', 'SEC-A1', 'S101', '2026-11-04', 'Absent',  'Unexcused absence'),
('ATT-029', 'SEC-A1', 'S101', '2026-11-09', 'Present', NULL),
('ATT-030', 'SEC-A1', 'S101', '2026-11-11', 'Present', NULL),
('ATT-031', 'SEC-A1', 'S101', '2026-11-16', 'Present', NULL),
('ATT-032', 'SEC-A1', 'S101', '2026-11-18', 'Present', NULL),
('ATT-033', 'SEC-A1', 'S101', '2026-11-23', 'Present', NULL),
('ATT-034', 'SEC-A1', 'S101', '2026-11-25', 'Present', NULL),
('ATT-035', 'SEC-A1', 'S101', '2026-11-30', 'Present', NULL),
('ATT-036', 'SEC-A1', 'S101', '2026-12-02', 'Present', NULL),
('ATT-037', 'SEC-A1', 'S101', '2026-12-07', 'Present', NULL),
('ATT-038', 'SEC-A1', 'S101', '2026-12-09', 'Present', NULL),
('ATT-039', 'SEC-A1', 'S101', '2026-12-14', 'Present', NULL),
('ATT-040', 'SEC-A1', 'S101', '2026-12-16', 'Present', NULL);

-- 10. Insert Examinations
INSERT INTO Examination (exam_id, course_code, exam_name, exam_date, total_marks, weightage_pct) VALUES
('EXM-01', 'CS101', 'Mid-Term Examination', '2026-10-15', 100.00, 40.00),
('EXM-02', 'CS101', 'Final Examination',    '2026-12-10', 100.00, 60.00);

-- 11. Insert Fee Structures
INSERT INTO FeeStructure (fee_structure_id, fee_category, amount, due_date) VALUES
('FEE-TUI-01', 'Tuition', 15000.00, '2026-09-30'),
('FEE-LAB-01', 'Lab',      2000.00, '2026-09-30');

-- 12. Insert Student_Fee Assessments
INSERT INTO Student_Fee (student_id, fee_structure_id, discount_applied, net_payable) VALUES
('S101', 'FEE-TUI-01',    0.00, 15000.00),
('S102', 'FEE-TUI-01', 2000.00, 13000.00),
('S103', 'FEE-LAB-01',    0.00,  2000.00);

-- 13. Insert Initial Payments (S101 has 10,000 paid out of 15,000 -> 5,000 pending)
INSERT INTO Payment (receipt_no, student_id, payment_date, amount_paid, payment_method, trans_reference) VALUES
('RCPT-2026-000', 'S101', '2026-08-15', 10000.00, 'Bank Transfer', 'NEFT11223344'),
('RCPT-2026-002', 'S102', '2026-08-20', 13000.00, 'UPI',           'UPI55443322');
