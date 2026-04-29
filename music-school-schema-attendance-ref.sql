-- Attendance table already exists in music-school-schema.sql (line 137)
-- This file is for reference only — no additional SQL needed for the database

-- The attendance table uses: attendance_date (NOT 'date')
-- Full column list:
--   id, student_id, teacher_id, attendance_date, status, make_up_lesson, notes, created_at
--   UNIQUE(student_id, attendance_date)
