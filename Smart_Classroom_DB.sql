-- =============================================================================
-- Smart Classroom Management and Academic Monitoring System
-- Complete MySQL 8.0.16+ setup script
-- Includes: schema, sample data, useful queries, 2 functions, 2 triggers,
--           and 4 stored procedures (including 2 cursor-based reports).
--
-- HOW TO RUN:
--   1. Open MySQL Workbench.
--   2. Open this file and execute the entire script.
--   3. Refresh Schemas and select Smart_Classroom_DB.
--
-- NOTE:
--   This script creates the database if it does not exist. It does not drop
--   existing tables or data. Run on a clean database for the sample IDs below.
--   Sample student/faculty records are fictional demonstration data.
-- =============================================================================

CREATE DATABASE IF NOT EXISTS Smart_Classroom_DB
  CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;
USE Smart_Classroom_DB;

-- -----------------------------------------------------------------------------
-- 1. TABLES
-- -----------------------------------------------------------------------------

CREATE TABLE IF NOT EXISTS Department (
    Department_ID INT AUTO_INCREMENT PRIMARY KEY,
    Department_Name VARCHAR(100) NOT NULL,
    Department_Code VARCHAR(20) NOT NULL UNIQUE,
    Office_Location VARCHAR(100),
    Contact_Email VARCHAR(150) UNIQUE
) ENGINE=InnoDB;

CREATE TABLE IF NOT EXISTS Student (
    Student_ID INT AUTO_INCREMENT PRIMARY KEY,
    First_Name VARCHAR(50) NOT NULL,
    Last_Name VARCHAR(50) NOT NULL,
    Email VARCHAR(150) NOT NULL UNIQUE,
    Phone VARCHAR(15),
    Date_of_Birth DATE,
    Admission_Date DATE NOT NULL,
    Semester INT NOT NULL,
    Section VARCHAR(10),
    Student_Status ENUM('Active','Graduated','Suspended','Withdrawn')
        NOT NULL DEFAULT 'Active',
    Department_ID INT NOT NULL,
    CONSTRAINT chk_student_semester CHECK (Semester BETWEEN 1 AND 8),
    CONSTRAINT fk_student_department FOREIGN KEY (Department_ID)
        REFERENCES Department(Department_ID)
) ENGINE=InnoDB;

CREATE TABLE IF NOT EXISTS Faculty (
    Faculty_ID INT AUTO_INCREMENT PRIMARY KEY,
    First_Name VARCHAR(50) NOT NULL,
    Last_Name VARCHAR(50) NOT NULL,
    Email VARCHAR(150) NOT NULL UNIQUE,
    Phone VARCHAR(15),
    Designation VARCHAR(60),
    Joining_Date DATE,
    Specialization VARCHAR(100),
    Faculty_Status ENUM('Active','On_Leave','Retired','Inactive')
        NOT NULL DEFAULT 'Active',
    Department_ID INT NOT NULL,
    CONSTRAINT fk_faculty_department FOREIGN KEY (Department_ID)
        REFERENCES Department(Department_ID)
) ENGINE=InnoDB;

CREATE TABLE IF NOT EXISTS Course (
    Course_ID INT AUTO_INCREMENT PRIMARY KEY,
    Course_Code VARCHAR(20) NOT NULL UNIQUE,
    Course_Name VARCHAR(100) NOT NULL,
    Credits INT NOT NULL,
    Semester INT NOT NULL,
    Course_Type VARCHAR(30),
    Course_Status ENUM('Active','Inactive','Completed')
        NOT NULL DEFAULT 'Active',
    Department_ID INT NOT NULL,
    CONSTRAINT chk_course_credits CHECK (Credits > 0),
    CONSTRAINT chk_course_semester CHECK (Semester BETWEEN 1 AND 8),
    CONSTRAINT fk_course_department FOREIGN KEY (Department_ID)
        REFERENCES Department(Department_ID)
) ENGINE=InnoDB;

CREATE TABLE IF NOT EXISTS Classroom (
    Classroom_ID INT AUTO_INCREMENT PRIMARY KEY,
    Room_Number VARCHAR(20) NOT NULL,
    Building_Name VARCHAR(80) NOT NULL,
    Floor_Number INT,
    Capacity INT NOT NULL,
    Room_Type VARCHAR(30),
    Room_Status ENUM('Available','Occupied','Maintenance','Inactive')
        NOT NULL DEFAULT 'Available',
    CONSTRAINT chk_classroom_capacity CHECK (Capacity > 0),
    CONSTRAINT uq_classroom_room UNIQUE (Building_Name, Room_Number)
) ENGINE=InnoDB;

CREATE TABLE IF NOT EXISTS Enrollment (
    Enrollment_ID INT AUTO_INCREMENT PRIMARY KEY,
    Student_ID INT NOT NULL,
    Course_ID INT NOT NULL,
    Enrollment_Date DATE NOT NULL,
    Semester INT NOT NULL,
    Academic_Year VARCHAR(9) NOT NULL,
    Enrollment_Status ENUM('Active','Completed','Dropped','Cancelled')
        NOT NULL DEFAULT 'Active',
    CONSTRAINT fk_enrollment_student FOREIGN KEY (Student_ID)
        REFERENCES Student(Student_ID),
    CONSTRAINT fk_enrollment_course FOREIGN KEY (Course_ID)
        REFERENCES Course(Course_ID),
    CONSTRAINT uq_student_course_term
        UNIQUE (Student_ID, Course_ID, Semester, Academic_Year)
) ENGINE=InnoDB;

CREATE TABLE IF NOT EXISTS Faculty_Course (
    Faculty_ID INT NOT NULL,
    Course_ID INT NOT NULL,
    Academic_Year VARCHAR(9) NOT NULL,
    Semester INT NOT NULL,
    PRIMARY KEY (Faculty_ID, Course_ID, Academic_Year, Semester),
    CONSTRAINT fk_fc_faculty FOREIGN KEY (Faculty_ID)
        REFERENCES Faculty(Faculty_ID),
    CONSTRAINT fk_fc_course FOREIGN KEY (Course_ID)
        REFERENCES Course(Course_ID)
) ENGINE=InnoDB;

CREATE TABLE IF NOT EXISTS Class_Schedule (
    Schedule_ID INT AUTO_INCREMENT PRIMARY KEY,
    Course_ID INT NOT NULL,
    Classroom_ID INT NOT NULL,
    Day VARCHAR(10),
    Start_Time TIME NOT NULL,
    End_Time TIME NOT NULL,
    Class_Date DATE,
    Schedule_Status ENUM('Scheduled','Completed','Cancelled','Postponed')
        NOT NULL DEFAULT 'Scheduled',
    CONSTRAINT chk_schedule_time CHECK (End_Time > Start_Time),
    CONSTRAINT fk_schedule_course FOREIGN KEY (Course_ID)
        REFERENCES Course(Course_ID),
    CONSTRAINT fk_schedule_classroom FOREIGN KEY (Classroom_ID)
        REFERENCES Classroom(Classroom_ID)
) ENGINE=InnoDB;

CREATE TABLE IF NOT EXISTS Attendance (
    Attendance_ID INT AUTO_INCREMENT PRIMARY KEY,
    Student_ID INT NOT NULL,
    Schedule_ID INT NOT NULL,
    Attendance_Date DATE NOT NULL,
    Attendance_Status ENUM('Present','Absent','Late') NOT NULL,
    Recorded_Time TIME,
    Remarks VARCHAR(255),
    CONSTRAINT fk_attendance_student FOREIGN KEY (Student_ID)
        REFERENCES Student(Student_ID),
    CONSTRAINT fk_attendance_schedule FOREIGN KEY (Schedule_ID)
        REFERENCES Class_Schedule(Schedule_ID),
    CONSTRAINT uq_student_schedule UNIQUE (Student_ID, Schedule_ID)
) ENGINE=InnoDB;

CREATE TABLE IF NOT EXISTS Assignment (
    Assignment_ID INT AUTO_INCREMENT PRIMARY KEY,
    Faculty_ID INT NOT NULL,
    Assignment_Title VARCHAR(150) NOT NULL,
    Description TEXT,
    Assigned_Date DATE NOT NULL,
    Due_Date DATE NOT NULL,
    Maximum_Marks DECIMAL(6,2) NOT NULL,
    Assignment_Status ENUM('Draft','Published','Closed','Cancelled')
        NOT NULL DEFAULT 'Draft',
    CONSTRAINT chk_assignment_marks CHECK (Maximum_Marks > 0),
    CONSTRAINT chk_assignment_dates CHECK (Due_Date >= Assigned_Date),
    CONSTRAINT fk_assignment_faculty FOREIGN KEY (Faculty_ID)
        REFERENCES Faculty(Faculty_ID)
) ENGINE=InnoDB;

CREATE TABLE IF NOT EXISTS Submission (
    Submission_ID INT AUTO_INCREMENT PRIMARY KEY,
    Assignment_ID INT NOT NULL,
    Student_ID INT NOT NULL,
    Submission_Date DATE,
    Submission_Time TIME,
    File_Reference VARCHAR(255),
    Obtained_Marks DECIMAL(6,2),
    Submission_Status ENUM('Submitted','Late','Not_Submitted','Resubmission')
        NOT NULL DEFAULT 'Submitted',
    Faculty_Remarks VARCHAR(255),
    CONSTRAINT fk_submission_assignment FOREIGN KEY (Assignment_ID)
        REFERENCES Assignment(Assignment_ID),
    CONSTRAINT fk_submission_student FOREIGN KEY (Student_ID)
        REFERENCES Student(Student_ID),
    CONSTRAINT chk_submission_marks CHECK
        (Obtained_Marks IS NULL OR Obtained_Marks >= 0),
    CONSTRAINT uq_assignment_student UNIQUE (Assignment_ID, Student_ID)
) ENGINE=InnoDB;

CREATE TABLE IF NOT EXISTS Examination (
    Exam_ID INT AUTO_INCREMENT PRIMARY KEY,
    Course_ID INT NOT NULL,
    Exam_Name VARCHAR(100) NOT NULL,
    Exam_Date DATE NOT NULL,
    Start_Time TIME,
    End_Time TIME,
    Maximum_Marks DECIMAL(6,2) NOT NULL,
    Exam_Type VARCHAR(30),
    Exam_Status ENUM('Scheduled','Completed','Cancelled','Postponed')
        NOT NULL DEFAULT 'Scheduled',
    CONSTRAINT chk_exam_marks CHECK (Maximum_Marks > 0),
    CONSTRAINT chk_exam_time CHECK
        (End_Time IS NULL OR Start_Time IS NULL OR End_Time > Start_Time),
    CONSTRAINT fk_exam_course FOREIGN KEY (Course_ID)
        REFERENCES Course(Course_ID)
) ENGINE=InnoDB;

CREATE TABLE IF NOT EXISTS Result (
    Result_ID INT AUTO_INCREMENT PRIMARY KEY,
    Student_ID INT NOT NULL,
    Exam_ID INT NOT NULL,
    Marks_Obtained DECIMAL(6,2),
    Grade VARCHAR(5),
    Result_Status ENUM('Pending','Published','Withheld')
        NOT NULL DEFAULT 'Pending',
    Published_Date DATE,
    CONSTRAINT fk_result_student FOREIGN KEY (Student_ID)
        REFERENCES Student(Student_ID),
    CONSTRAINT fk_result_exam FOREIGN KEY (Exam_ID)
        REFERENCES Examination(Exam_ID),
    CONSTRAINT chk_result_marks CHECK
        (Marks_Obtained IS NULL OR Marks_Obtained >= 0),
    CONSTRAINT uq_student_exam UNIQUE (Student_ID, Exam_ID)
) ENGINE=InnoDB;

CREATE TABLE IF NOT EXISTS Learning_Resource (
    Resource_ID INT AUTO_INCREMENT PRIMARY KEY,
    Faculty_ID INT NOT NULL,
    Course_ID INT NOT NULL,
    Resource_Title VARCHAR(150) NOT NULL,
    Resource_Type VARCHAR(40),
    Upload_Date DATE NOT NULL,
    Resource_Link VARCHAR(255),
    Resource_Status ENUM('Available','Archived','Removed')
        NOT NULL DEFAULT 'Available',
    CONSTRAINT fk_resource_faculty FOREIGN KEY (Faculty_ID)
        REFERENCES Faculty(Faculty_ID),
    CONSTRAINT fk_resource_course FOREIGN KEY (Course_ID)
        REFERENCES Course(Course_ID)
) ENGINE=InnoDB;

-- -----------------------------------------------------------------------------
-- 2. SAMPLE DATA (fictional records; INSERT IGNORE makes reruns safer)
-- -----------------------------------------------------------------------------

INSERT IGNORE INTO Department
(Department_ID, Department_Name, Department_Code, Office_Location, Contact_Email)
VALUES
(1, 'Computer Science and Engineering', 'CSE', 'Block A', 'cse@example.edu');

INSERT IGNORE INTO Student
(Student_ID, First_Name, Last_Name, Email, Phone, Date_of_Birth,
 Admission_Date, Semester, Section, Student_Status, Department_ID)
VALUES
(101, 'Aarav', 'Sharma', 'aarav@example.edu', '9876500101',
 '2007-04-12', '2025-08-01', 3, 'G-16', 'Active', 1),
(102, 'Riya', 'Verma', 'riya@example.edu', '9876500102',
 '2007-09-18', '2025-08-01', 3, 'G-16', 'Active', 1);

INSERT IGNORE INTO Faculty
(Faculty_ID, First_Name, Last_Name, Email, Phone, Designation,
 Joining_Date, Specialization, Faculty_Status, Department_ID)
VALUES
(201, 'Neha', 'Kapoor', 'neha.kapoor@example.edu', '9876500201',
 'Assistant Professor', '2021-07-15', 'DBMS', 'Active', 1);

INSERT IGNORE INTO Course
(Course_ID, Course_Code, Course_Name, Credits, Semester,
 Course_Type, Course_Status, Department_ID)
VALUES
(301, '24CSE209', 'Database Management Systems', 4, 3, 'Core', 'Active', 1),
(302, '24CSE210', 'Operating Systems', 4, 3, 'Core', 'Active', 1);

INSERT IGNORE INTO Classroom
(Classroom_ID, Room_Number, Building_Name, Floor_Number, Capacity, Room_Type, Room_Status)
VALUES
(401, 'A-204', 'Academic Block A', 2, 60, 'Lecture Hall', 'Available');

INSERT IGNORE INTO Enrollment
(Enrollment_ID, Student_ID, Course_ID, Enrollment_Date, Semester, Academic_Year, Enrollment_Status)
VALUES
(501, 101, 301, '2026-08-01', 3, '2026-2027', 'Active'),
(502, 102, 301, '2026-08-01', 3, '2026-2027', 'Active'),
(503, 101, 302, '2026-08-02', 3, '2026-2027', 'Active');

INSERT IGNORE INTO Faculty_Course
(Faculty_ID, Course_ID, Academic_Year, Semester)
VALUES (201, 301, '2026-2027', 3), (201, 302, '2026-2027', 3);

INSERT IGNORE INTO Class_Schedule
(Schedule_ID, Course_ID, Classroom_ID, Day, Start_Time, End_Time, Class_Date, Schedule_Status)
VALUES
(601, 301, 401, 'Monday', '09:00:00', '10:00:00', '2026-11-23', 'Completed'),
(602, 302, 401, 'Monday', '10:15:00', '11:15:00', '2026-11-23', 'Completed'),
(603, 301, 401, 'Tuesday', '09:00:00', '10:00:00', '2026-11-24', 'Scheduled');

INSERT IGNORE INTO Attendance
(Attendance_ID, Student_ID, Schedule_ID, Attendance_Date, Attendance_Status, Recorded_Time, Remarks)
VALUES
(701, 101, 601, '2026-11-23', 'Present', '09:02:00', 'On time'),
(702, 102, 601, '2026-11-23', 'Late', '09:12:00', 'Arrived late'),
(703, 101, 602, '2026-11-23', 'Present', '10:14:00', 'On time');

INSERT IGNORE INTO Assignment
(Assignment_ID, Faculty_ID, Assignment_Title, Description, Assigned_Date, Due_Date, Maximum_Marks, Assignment_Status)
VALUES
(801, 201, 'Normalization Worksheet', 'FD and normal-form practice',
 '2026-11-01', '2026-11-25', 20.00, 'Published');

INSERT IGNORE INTO Submission
(Submission_ID, Assignment_ID, Student_ID, Submission_Date, Submission_Time,
 File_Reference, Obtained_Marks, Submission_Status, Faculty_Remarks)
VALUES
(901, 801, 101, '2026-11-20', '18:20:00', 'files/aarav_norm.pdf', 18.00, 'Submitted', 'Good work'),
(902, 801, 102, '2026-11-21', '17:10:00', 'files/riya_norm.pdf', 16.50, 'Submitted', 'Revise key analysis');

INSERT IGNORE INTO Examination
(Exam_ID, Course_ID, Exam_Name, Exam_Date, Start_Time, End_Time, Maximum_Marks, Exam_Type, Exam_Status)
VALUES
(1001, 301, 'DBMS Midterm', '2026-11-15', '10:00:00', '11:30:00', 50.00, 'Midterm', 'Completed');

INSERT IGNORE INTO Result
(Result_ID, Student_ID, Exam_ID, Marks_Obtained, Grade, Result_Status, Published_Date)
VALUES
(1101, 101, 1001, 44.00, 'A', 'Published', '2026-11-18'),
(1102, 102, 1001, 39.00, 'B+', 'Published', '2026-11-18');

INSERT IGNORE INTO Learning_Resource
(Resource_ID, Faculty_ID, Course_ID, Resource_Title, Resource_Type, Upload_Date, Resource_Link, Resource_Status)
VALUES
(1201, 201, 301, 'Normalization Notes', 'PDF', '2026-11-05',
 'https://example.edu/dbms/normalization.pdf', 'Available'),
(1202, 201, 302, 'Process Scheduling Slides', 'PPT', '2026-11-06',
 'https://example.edu/os/scheduling.pptx', 'Available');

-- -----------------------------------------------------------------------------
-- 3. USEFUL JOIN / AGGREGATE QUERIES
-- -----------------------------------------------------------------------------

-- Q1: Students, their department and enrolled courses
SELECT s.Student_ID, CONCAT(s.First_Name, ' ', s.Last_Name) AS Student_Name,
       d.Department_Name, c.Course_Name, e.Semester, e.Academic_Year
FROM Student s
JOIN Department d ON d.Department_ID = s.Department_ID
JOIN Enrollment e ON e.Student_ID = s.Student_ID
JOIN Course c ON c.Course_ID = e.Course_ID
ORDER BY s.Student_ID, c.Course_ID;

-- Q2: Timetable with classroom details
SELECT cs.Schedule_ID, c.Course_Name, cs.Class_Date, cs.Day,
       cs.Start_Time, cs.End_Time, cl.Building_Name, cl.Room_Number
FROM Class_Schedule cs
JOIN Course c ON c.Course_ID = cs.Course_ID
JOIN Classroom cl ON cl.Classroom_ID = cs.Classroom_ID
ORDER BY cs.Class_Date, cs.Start_Time;

-- Q3: Attendance summary by student and course
SELECT s.Student_ID, CONCAT(s.First_Name, ' ', s.Last_Name) AS Student_Name,
       c.Course_Name,
       COUNT(a.Attendance_ID) AS Recorded_Classes,
       SUM(a.Attendance_Status IN ('Present','Late')) AS Attended_Classes
FROM Student s
JOIN Attendance a ON a.Student_ID = s.Student_ID
JOIN Class_Schedule cs ON cs.Schedule_ID = a.Schedule_ID
JOIN Course c ON c.Course_ID = cs.Course_ID
GROUP BY s.Student_ID, Student_Name, c.Course_ID, c.Course_Name;

-- Q4: Assignment marks with student names
SELECT sub.Submission_ID, a.Assignment_Title,
       CONCAT(s.First_Name, ' ', s.Last_Name) AS Student_Name,
       sub.Obtained_Marks, a.Maximum_Marks, sub.Submission_Status
FROM Submission sub
JOIN Assignment a ON a.Assignment_ID = sub.Assignment_ID
JOIN Student s ON s.Student_ID = sub.Student_ID
ORDER BY a.Assignment_ID, s.Student_ID;

-- -----------------------------------------------------------------------------
-- 4. STORED FUNCTIONS (2)
-- -----------------------------------------------------------------------------

DELIMITER $$

CREATE FUNCTION CalculateAttendancePercentage(
    p_Student_ID INT,
    p_Course_ID INT
)
RETURNS DECIMAL(5,2)
READS SQL DATA
BEGIN
    DECLARE v_total INT DEFAULT 0;
    DECLARE v_attended INT DEFAULT 0;

    SELECT COUNT(*),
           COALESCE(SUM(a.Attendance_Status IN ('Present','Late')), 0)
      INTO v_total, v_attended
    FROM Attendance a
    JOIN Class_Schedule cs ON cs.Schedule_ID = a.Schedule_ID
    WHERE a.Student_ID = p_Student_ID
      AND cs.Course_ID = p_Course_ID
      AND cs.Schedule_Status <> 'Cancelled';

    IF v_total = 0 THEN
        RETURN 0.00;
    END IF;

    RETURN ROUND((v_attended / v_total) * 100, 2);
END$$

CREATE FUNCTION CalculateAssignmentPercentage(
    p_Student_ID INT,
    p_Assignment_ID INT
)
RETURNS DECIMAL(5,2)
READS SQL DATA
BEGIN
    DECLARE v_obtained DECIMAL(8,2);
    DECLARE v_maximum DECIMAL(8,2);

    SELECT MAX(sub.Obtained_Marks), MAX(a.Maximum_Marks)
      INTO v_obtained, v_maximum
    FROM Submission sub
    JOIN Assignment a ON a.Assignment_ID = sub.Assignment_ID
    WHERE sub.Student_ID = p_Student_ID
      AND sub.Assignment_ID = p_Assignment_ID;

    IF v_obtained IS NULL OR v_maximum IS NULL OR v_maximum = 0 THEN
        RETURN 0.00;
    END IF;

    RETURN ROUND((v_obtained / v_maximum) * 100, 2);
END$$

-- -----------------------------------------------------------------------------
-- 5. TRIGGERS (2)
-- -----------------------------------------------------------------------------

CREATE TRIGGER ValidateAssignmentMarks
BEFORE INSERT ON Submission
FOR EACH ROW
BEGIN
    DECLARE v_maximum DECIMAL(6,2);

    SELECT Maximum_Marks INTO v_maximum
    FROM Assignment
    WHERE Assignment_ID = NEW.Assignment_ID;

    IF NEW.Obtained_Marks IS NOT NULL
       AND (NEW.Obtained_Marks < 0 OR NEW.Obtained_Marks > v_maximum) THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Obtained marks must be between zero and assignment maximum marks';
    END IF;
END$$

CREATE TRIGGER ValidateAttendance
BEFORE INSERT ON Attendance
FOR EACH ROW
BEGIN
    DECLARE v_schedule_status VARCHAR(20);
    DECLARE v_enrollment_count INT DEFAULT 0;

    SELECT Schedule_Status INTO v_schedule_status
    FROM Class_Schedule
    WHERE Schedule_ID = NEW.Schedule_ID;

    IF v_schedule_status = 'Cancelled' THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Attendance cannot be recorded for a cancelled class';
    END IF;

    SELECT COUNT(*) INTO v_enrollment_count
    FROM Enrollment e
    JOIN Class_Schedule cs ON cs.Course_ID = e.Course_ID
    WHERE e.Student_ID = NEW.Student_ID
      AND cs.Schedule_ID = NEW.Schedule_ID
      AND e.Enrollment_Status = 'Active';

    IF v_enrollment_count = 0 THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Student must have active enrollment in the scheduled course';
    END IF;
END$$

-- -----------------------------------------------------------------------------
-- 6. STORED PROCEDURES (4; two use cursors)
-- -----------------------------------------------------------------------------

-- Cursor procedure 1: one attendance report row for every enrolled student.
CREATE PROCEDURE StudentAttendanceReport(IN p_Course_ID INT)
BEGIN
    DECLARE v_done INT DEFAULT 0;
    DECLARE v_student_id INT;
    DECLARE v_first_name VARCHAR(50);
    DECLARE v_last_name VARCHAR(50);
    DECLARE v_total INT;
    DECLARE v_attended INT;

    DECLARE student_cursor CURSOR FOR
        SELECT DISTINCT s.Student_ID, s.First_Name, s.Last_Name
        FROM Student s
        JOIN Enrollment e ON e.Student_ID = s.Student_ID
        WHERE e.Course_ID = p_Course_ID
          AND e.Enrollment_Status = 'Active'
        ORDER BY s.Student_ID;

    DECLARE CONTINUE HANDLER FOR NOT FOUND SET v_done = 1;

    DROP TEMPORARY TABLE IF EXISTS tmp_student_attendance_report;
    CREATE TEMPORARY TABLE tmp_student_attendance_report (
        Student_ID INT,
        Student_Name VARCHAR(110),
        Total_Classes INT,
        Attended_Classes INT,
        Attendance_Percentage DECIMAL(5,2)
    );

    OPEN student_cursor;

    attendance_loop: LOOP
        FETCH student_cursor INTO v_student_id, v_first_name, v_last_name;
        IF v_done = 1 THEN
            LEAVE attendance_loop;
        END IF;

        SELECT COUNT(*),
               COALESCE(SUM(a.Attendance_Status IN ('Present','Late')), 0)
          INTO v_total, v_attended
        FROM Class_Schedule cs
        LEFT JOIN Attendance a
          ON a.Schedule_ID = cs.Schedule_ID
         AND a.Student_ID = v_student_id
        WHERE cs.Course_ID = p_Course_ID
          AND cs.Schedule_Status <> 'Cancelled';

        INSERT INTO tmp_student_attendance_report
        VALUES (
            v_student_id,
            CONCAT(v_first_name, ' ', v_last_name),
            v_total,
            v_attended,
            IF(v_total = 0, 0.00, ROUND(v_attended * 100.0 / v_total, 2))
        );
    END LOOP;

    CLOSE student_cursor;

    SELECT * FROM tmp_student_attendance_report ORDER BY Student_ID;
END$$

-- Cursor procedure 2: examination results for students enrolled in a course.
CREATE PROCEDURE ExaminationResultReport(IN p_Exam_ID INT)
BEGIN
    DECLARE v_done INT DEFAULT 0;
    DECLARE v_student_id INT;
    DECLARE v_student_name VARCHAR(110);
    DECLARE v_marks DECIMAL(6,2);
    DECLARE v_grade VARCHAR(5);
    DECLARE v_maximum DECIMAL(6,2);

    DECLARE result_cursor CURSOR FOR
        SELECT s.Student_ID,
               CONCAT(s.First_Name, ' ', s.Last_Name),
               r.Marks_Obtained,
               r.Grade
        FROM Result r
        JOIN Student s ON s.Student_ID = r.Student_ID
        WHERE r.Exam_ID = p_Exam_ID
        ORDER BY s.Student_ID;

    DECLARE CONTINUE HANDLER FOR NOT FOUND SET v_done = 1;

    SELECT Maximum_Marks INTO v_maximum
    FROM Examination WHERE Exam_ID = p_Exam_ID;

    DROP TEMPORARY TABLE IF EXISTS tmp_examination_result_report;
    CREATE TEMPORARY TABLE tmp_examination_result_report (
        Student_ID INT,
        Student_Name VARCHAR(110),
        Marks_Obtained DECIMAL(6,2),
        Maximum_Marks DECIMAL(6,2),
        Grade VARCHAR(5),
        Percentage DECIMAL(5,2)
    );

    OPEN result_cursor;

    result_loop: LOOP
        FETCH result_cursor
        INTO v_student_id, v_student_name, v_marks, v_grade;

        IF v_done = 1 THEN
            LEAVE result_loop;
        END IF;

        INSERT INTO tmp_examination_result_report
        VALUES (
            v_student_id, v_student_name, v_marks, v_maximum, v_grade,
            IF(v_marks IS NULL OR v_maximum = 0, NULL,
               ROUND(v_marks * 100.0 / v_maximum, 2))
        );
    END LOOP;

    CLOSE result_cursor;

    SELECT * FROM tmp_examination_result_report ORDER BY Student_ID;
END$$

-- Procedure 3: validated attendance insertion with rollback handler.
CREATE PROCEDURE RecordStudentAttendance(
    IN p_Student_ID INT,
    IN p_Schedule_ID INT,
    IN p_Attendance_Date DATE,
    IN p_Attendance_Status VARCHAR(10),
    IN p_Recorded_Time TIME,
    IN p_Remarks VARCHAR(255)
)
BEGIN
    DECLARE v_exists INT DEFAULT 0;
    DECLARE v_course_id INT;
    DECLARE v_status VARCHAR(20);
    DECLARE v_enrolled INT DEFAULT 0;

    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        RESIGNAL;
    END;

    START TRANSACTION;

    IF p_Attendance_Status NOT IN ('Present','Absent','Late') THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Invalid attendance status';
    END IF;

    SELECT COUNT(*) INTO v_exists
    FROM Student WHERE Student_ID = p_Student_ID AND Student_Status = 'Active';

    IF v_exists = 0 THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Active student does not exist';
    END IF;

    SELECT Course_ID, Schedule_Status
      INTO v_course_id, v_status
    FROM Class_Schedule
    WHERE Schedule_ID = p_Schedule_ID;

    IF v_status = 'Cancelled' THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Cannot record attendance for cancelled class';
    END IF;

    SELECT COUNT(*) INTO v_enrolled
    FROM Enrollment
    WHERE Student_ID = p_Student_ID
      AND Course_ID = v_course_id
      AND Enrollment_Status = 'Active';

    IF v_enrolled = 0 THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Student is not actively enrolled in this course';
    END IF;

    INSERT INTO Attendance
    (Student_ID, Schedule_ID, Attendance_Date, Attendance_Status, Recorded_Time, Remarks)
    VALUES
    (p_Student_ID, p_Schedule_ID, p_Attendance_Date,
     p_Attendance_Status, p_Recorded_Time, p_Remarks);

    COMMIT;
END$$

-- Procedure 4: validated assignment submission with rollback handler.
CREATE PROCEDURE SubmitStudentAssignment(
    IN p_Assignment_ID INT,
    IN p_Student_ID INT,
    IN p_Submission_Date DATE,
    IN p_Submission_Time TIME,
    IN p_File_Reference VARCHAR(255)
)
BEGIN
    DECLARE v_exists INT DEFAULT 0;
    DECLARE v_due_date DATE;
    DECLARE v_assignment_status VARCHAR(20);
    DECLARE v_submission_status VARCHAR(20);

    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        RESIGNAL;
    END;

    START TRANSACTION;

    SELECT COUNT(*) INTO v_exists
    FROM Student WHERE Student_ID = p_Student_ID AND Student_Status = 'Active';

    IF v_exists = 0 THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Active student does not exist';
    END IF;

    SELECT Due_Date, Assignment_Status
      INTO v_due_date, v_assignment_status
    FROM Assignment
    WHERE Assignment_ID = p_Assignment_ID;

    IF v_assignment_status NOT IN ('Published') THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Assignment is not open for submissions';
    END IF;

    SET v_submission_status =
        IF(p_Submission_Date > v_due_date, 'Late', 'Submitted');

    INSERT INTO Submission
    (Assignment_ID, Student_ID, Submission_Date, Submission_Time,
     File_Reference, Submission_Status)
    VALUES
    (p_Assignment_ID, p_Student_ID, p_Submission_Date, p_Submission_Time,
     p_File_Reference, v_submission_status);

    COMMIT;
END$$

DELIMITER ;

-- -----------------------------------------------------------------------------
-- 7. EXAMPLE EXECUTION
-- Run these individually as needed. Attendance/submission examples use the
-- unused sample schedule/assignment/student combinations to avoid duplicates.
-- -----------------------------------------------------------------------------

-- Functions:
SELECT CalculateAttendancePercentage(101, 301) AS Attendance_Percentage;
SELECT CalculateAssignmentPercentage(101, 801) AS Assignment_Percentage;

-- Cursor reports:
CALL StudentAttendanceReport(301);
CALL ExaminationResultReport(1001);

-- Stored procedure examples (uncomment to insert demonstration rows):
-- CALL RecordStudentAttendance(102, 603, '2026-11-24', 'Present', '09:03:00', 'On time');
-- CALL SubmitStudentAssignment(801, 102, '2026-11-22', '17:30:00', 'files/riya_resubmission.pdf');

-- -----------------------------------------------------------------------------
-- 8. DATABASE OBJECT VERIFICATION
-- -----------------------------------------------------------------------------

SHOW TABLES;

SELECT ROUTINE_TYPE, ROUTINE_NAME
FROM information_schema.ROUTINES
WHERE ROUTINE_SCHEMA = DATABASE()
ORDER BY ROUTINE_TYPE, ROUTINE_NAME;

SELECT TRIGGER_NAME, EVENT_MANIPULATION, EVENT_OBJECT_TABLE
FROM information_schema.TRIGGERS
WHERE TRIGGER_SCHEMA = DATABASE()
ORDER BY TRIGGER_NAME;

-- End of Smart Classroom Management System database script.
