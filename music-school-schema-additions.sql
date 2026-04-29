-- ============================================
-- ADDITIONS TO EXISTING SCHEMA
-- Run this AFTER the original schema already exists
-- ============================================

-- ============================================
-- SCHEDULES (NEW)
-- ============================================

CREATE TABLE IF NOT EXISTS public.schedules (
  id UUID DEFAULT uuid_generate_v4() PRIMARY KEY,
  student_id UUID NOT NULL REFERENCES public.students(id) ON DELETE CASCADE,
  day_of_week INTEGER NOT NULL CHECK (day_of_week >= 0 AND day_of_week <= 6),
  start_time TIME NOT NULL,
  end_time TIME NOT NULL,
  room TEXT,
  status TEXT DEFAULT 'active' CHECK (status IN ('active', 'cancelled', 'paused')),
  created_at TIMESTAMPTZ DEFAULT NOW()
);

-- ============================================
-- ACTIVITIES (NEW)
-- ============================================

CREATE TABLE IF NOT EXISTS public.activities (
  id UUID DEFAULT uuid_generate_v4() PRIMARY KEY,
  user_id UUID REFERENCES public.profiles(id),
  activity_type TEXT NOT NULL,
  description TEXT NOT NULL,
  entity_id UUID,
  created_at TIMESTAMPTZ DEFAULT NOW()
);

-- ============================================
-- RLS — SCHEDULES
-- ============================================

ALTER TABLE public.schedules ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS "Authenticated users can read schedules" ON public.schedules;
CREATE POLICY "Authenticated users can read schedules"
  ON public.schedules FOR SELECT USING (auth.role() = 'authenticated');

DROP POLICY IF EXISTS "Authenticated users can insert schedules" ON public.schedules;
CREATE POLICY "Authenticated users can insert schedules"
  ON public.schedules FOR INSERT WITH CHECK (auth.role() = 'authenticated');

DROP POLICY IF EXISTS "Authenticated users can update schedules" ON public.schedules;
CREATE POLICY "Authenticated users can update schedules"
  ON public.schedules FOR UPDATE USING (auth.role() = 'authenticated');

DROP POLICY IF EXISTS "Authenticated users can delete schedules" ON public.schedules;
CREATE POLICY "Authenticated users can delete schedules"
  ON public.schedules FOR DELETE USING (auth.role() = 'authenticated');

-- ============================================
-- RLS — ACTIVITIES
-- ============================================

ALTER TABLE public.activities ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS "Authenticated users can read activities" ON public.activities;
CREATE POLICY "Authenticated users can read activities"
  ON public.activities FOR SELECT USING (auth.role() = 'authenticated');

DROP POLICY IF EXISTS "Authenticated users can insert activities" ON public.activities;
CREATE POLICY "Authenticated users can insert activities"
  ON public.activities FOR INSERT WITH CHECK (auth.role() = 'authenticated');

-- ============================================
-- AUTO-LOG ACTIVITIES FUNCTION
-- ============================================

CREATE OR REPLACE FUNCTION public.log_activity()
RETURNS TRIGGER AS $$
DECLARE
  desc_text TEXT;
  act_type TEXT;
BEGIN
  IF TG_TABLE_NAME = 'students' AND TG_OP = 'INSERT' THEN
    act_type := 'student_added';
    desc_text := 'New student ' || NEW.name || ' was added to the roster';
  ELSIF TG_TABLE_NAME = 'book_issuances' AND TG_OP = 'INSERT' THEN
    act_type := 'book_issued';
    desc_text := 'A book was issued';
  ELSIF TG_TABLE_NAME = 'reports' AND TG_OP = 'INSERT' THEN
    act_type := 'report_generated';
    desc_text := 'A progress report was generated';
  ELSIF TG_TABLE_NAME = 'observations' AND TG_OP = 'INSERT' THEN
    act_type := 'observation_added';
    desc_text := 'A new observation was recorded';
  ELSE
    RETURN NEW;
  END IF;

  INSERT INTO public.activities (user_id, activity_type, description, entity_id)
  VALUES (auth.uid(), act_type, desc_text, NEW.id);

  RETURN NEW;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- ============================================
-- TRIGGERS (use OR REPLACE to avoid duplicates)
-- ============================================

DROP TRIGGER IF EXISTS on_student_insert_activity ON public.students;
CREATE TRIGGER on_student_insert_activity
  AFTER INSERT ON public.students
  FOR EACH ROW EXECUTE FUNCTION public.log_activity();

DROP TRIGGER IF EXISTS on_issuance_insert_activity ON public.book_issuances;
CREATE TRIGGER on_issuance_insert_activity
  AFTER INSERT ON public.book_issuances
  FOR EACH ROW EXECUTE FUNCTION public.log_activity();

DROP TRIGGER IF EXISTS on_report_insert_activity ON public.reports;
CREATE TRIGGER on_report_insert_activity
  AFTER INSERT ON public.reports
  FOR EACH ROW EXECUTE FUNCTION public.log_activity();

DROP TRIGGER IF EXISTS on_observation_insert_activity ON public.observations;
CREATE TRIGGER on_observation_insert_activity
  AFTER INSERT ON public.observations
  FOR EACH ROW EXECUTE FUNCTION public.log_activity();

-- ============================================
-- FEATURE 1: STUDENT DROPOUT WARNING
-- ============================================

CREATE TABLE IF NOT EXISTS public.dropout_risk_scores (
  id UUID DEFAULT uuid_generate_v4() PRIMARY KEY,
  student_id UUID NOT NULL REFERENCES public.students(id) ON DELETE CASCADE UNIQUE,
  score INTEGER DEFAULT 50 CHECK (score >= 0 AND score <= 100),
  attendance_score INTEGER DEFAULT 50,
  fee_score INTEGER DEFAULT 50,
  trinity_score INTEGER DEFAULT 50,
  observation_score INTEGER DEFAULT 50,
  last_attendance_drop_date DATE,
  last_negative_observation_date DATE,
  calculated_at TIMESTAMPTZ DEFAULT NOW(),
  created_at TIMESTAMPTZ DEFAULT NOW()
);

ALTER TABLE public.dropout_risk_scores ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS "Authenticated users can read dropout_scores" ON public.dropout_risk_scores;
CREATE POLICY "Authenticated users can read dropout_scores"
  ON public.dropout_risk_scores FOR SELECT USING (auth.role() = 'authenticated');

DROP POLICY IF EXISTS "Authenticated users can insert dropout_scores" ON public.dropout_risk_scores;
CREATE POLICY "Authenticated users can insert dropout_scores"
  ON public.dropout_risk_scores FOR INSERT WITH CHECK (auth.role() = 'authenticated');

DROP POLICY IF EXISTS "Authenticated users can update dropout_scores" ON public.dropout_risk_scores;
CREATE POLICY "Authenticated users can update dropout_scores"
  ON public.dropout_risk_scores FOR UPDATE USING (auth.role() = 'authenticated');

-- ============================================
-- FEATURE 2: MAKE-UP CLASS TRACKER
-- ============================================

CREATE TABLE IF NOT EXISTS public.make_up_tracking (
  id UUID DEFAULT uuid_generate_v4() PRIMARY KEY,
  absence_id UUID NOT NULL REFERENCES public.attendance(id) ON DELETE CASCADE,
  student_id UUID NOT NULL REFERENCES public.students(id) ON DELETE CASCADE,
  status TEXT DEFAULT 'owed' CHECK (status IN ('owed', 'scheduled', 'completed')),
  scheduled_date DATE,
  completed_date DATE,
  notes TEXT,
  created_at TIMESTAMPTZ DEFAULT NOW(),
  updated_at TIMESTAMPTZ DEFAULT NOW()
);

ALTER TABLE public.make_up_tracking ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS "Authenticated users can read makeup" ON public.make_up_tracking;
CREATE POLICY "Authenticated users can read makeup"
  ON public.make_up_tracking FOR SELECT USING (auth.role() = 'authenticated');

DROP POLICY IF EXISTS "Authenticated users can insert makeup" ON public.make_up_tracking;
CREATE POLICY "Authenticated users can insert makeup"
  ON public.make_up_tracking FOR INSERT WITH CHECK (auth.role() = 'authenticated');

DROP POLICY IF EXISTS "Authenticated users can update makeup" ON public.make_up_tracking;
CREATE POLICY "Authenticated users can update makeup"
  ON public.make_up_tracking FOR UPDATE USING (auth.role() = 'authenticated');

DROP POLICY IF EXISTS "Authenticated users can delete makeup" ON public.make_up_tracking;
CREATE POLICY "Authenticated users can delete makeup"
  ON public.make_up_tracking FOR DELETE USING (auth.role() = 'authenticated');

-- Auto-create make-up entry when an absence is recorded
CREATE OR REPLACE FUNCTION public.create_makeup_on_absence()
RETURNS TRIGGER AS $$
BEGIN
  IF NEW.status IN ('absent', 'excused') THEN
    INSERT INTO public.make_up_tracking (absence_id, student_id, status)
    VALUES (NEW.id, NEW.student_id, 'owed');
  END IF;
  RETURN NEW;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

DROP TRIGGER IF EXISTS on_attendance_absent_makeup ON public.attendance;
CREATE TRIGGER on_attendance_absent_makeup
  AFTER INSERT ON public.attendance
  FOR EACH ROW EXECUTE FUNCTION public.create_makeup_on_absence();

-- ============================================
-- FEATURE 3: TEACHER HANDOVER NOTES
-- ============================================

CREATE TABLE IF NOT EXISTS public.handover_notes (
  id UUID DEFAULT uuid_generate_v4() PRIMARY KEY,
  student_id UUID NOT NULL REFERENCES public.students(id) ON DELETE CASCADE,
  author_teacher_id UUID REFERENCES public.profiles(id),
  content TEXT NOT NULL,
  created_at TIMESTAMPTZ DEFAULT NOW(),
  updated_at TIMESTAMPTZ DEFAULT NOW()
);

ALTER TABLE public.handover_notes ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS "Authenticated users can read handover" ON public.handover_notes;
CREATE POLICY "Authenticated users can read handover"
  ON public.handover_notes FOR SELECT USING (auth.role() = 'authenticated');

DROP POLICY IF EXISTS "Authenticated users can insert handover" ON public.handover_notes;
CREATE POLICY "Authenticated users can insert handover"
  ON public.handover_notes FOR INSERT WITH CHECK (auth.role() = 'authenticated');

DROP POLICY IF EXISTS "Authenticated users can update handover" ON public.handover_notes;
CREATE POLICY "Authenticated users can update handover"
  ON public.handover_notes FOR UPDATE USING (auth.role() = 'authenticated');

DROP TRIGGER IF EXISTS update_handover_notes_updated_at ON public.handover_notes;
CREATE TRIGGER update_handover_notes_updated_at
  BEFORE UPDATE ON public.handover_notes
  FOR EACH ROW EXECUTE FUNCTION public.update_updated_at();

-- ============================================
-- FEATURE 4: TRINITY EXAM ROI TRACKER
-- ============================================

CREATE TABLE IF NOT EXISTS public.trinity_exam_records (
  id UUID DEFAULT uuid_generate_v4() PRIMARY KEY,
  student_id UUID NOT NULL REFERENCES public.students(id) ON DELETE CASCADE,
  entered_by UUID REFERENCES public.profiles(id),
  exam_date DATE NOT NULL,
  grade_level INTEGER NOT NULL CHECK (grade_level >= 1 AND grade_level <= 8),
  result TEXT NOT NULL CHECK (result IN ('passed', 'merit', 'distinction', 'fail')),
  created_at TIMESTAMPTZ DEFAULT NOW()
);

ALTER TABLE public.trinity_exam_records ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS "Authenticated users can read trinity" ON public.trinity_exam_records;
CREATE POLICY "Authenticated users can read trinity"
  ON public.trinity_exam_records FOR SELECT USING (auth.role() = 'authenticated');

DROP POLICY IF EXISTS "Authenticated users can insert trinity" ON public.trinity_exam_records;
CREATE POLICY "Authenticated users can insert trinity"
  ON public.trinity_exam_records FOR INSERT WITH CHECK (auth.role() = 'authenticated');

DROP POLICY IF EXISTS "Authenticated users can update trinity" ON public.trinity_exam_records;
CREATE POLICY "Authenticated users can update trinity"
  ON public.trinity_exam_records FOR UPDATE USING (auth.role() = 'authenticated');

DROP POLICY IF EXISTS "Authenticated users can delete trinity" ON public.trinity_exam_records;
CREATE POLICY "Authenticated users can delete trinity"
  ON public.trinity_exam_records FOR DELETE USING (auth.role() = 'authenticated');

-- ============================================
-- FEATURE 5: PARENT COMMUNICATION LOG
-- ============================================

CREATE TABLE IF NOT EXISTS public.parent_communications (
  id UUID DEFAULT uuid_generate_v4() PRIMARY KEY,
  student_id UUID NOT NULL REFERENCES public.students(id) ON DELETE CASCADE,
  teacher_id UUID REFERENCES public.profiles(id),
  channel TEXT NOT NULL CHECK (channel IN ('WhatsApp', 'call', 'email', 'in-person')),
  subject TEXT NOT NULL,
  content TEXT,
  created_at TIMESTAMPTZ DEFAULT NOW()
);

ALTER TABLE public.parent_communications ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS "Authenticated users can read comms" ON public.parent_communications;
CREATE POLICY "Authenticated users can read comms"
  ON public.parent_communications FOR SELECT USING (auth.role() = 'authenticated');

DROP POLICY IF EXISTS "Authenticated users can insert comms" ON public.parent_communications;
CREATE POLICY "Authenticated users can insert comms"
  ON public.parent_communications FOR INSERT WITH CHECK (auth.role() = 'authenticated');

-- ============================================
-- FEATURE 6: WAITING LIST / LEADS
-- ============================================

CREATE TABLE IF NOT EXISTS public.waiting_list (
  id UUID DEFAULT uuid_generate_v4() PRIMARY KEY,
  parent_name TEXT NOT NULL,
  student_name TEXT,
  instrument TEXT DEFAULT 'Piano',
  phone TEXT,
  email TEXT,
  enquiry_date DATE DEFAULT CURRENT_DATE,
  status TEXT DEFAULT 'waiting' CHECK (status IN ('waiting', 'converted', 'expired')),
  converted_student_id UUID REFERENCES public.students(id),
  follow_up_date DATE,
  notes TEXT,
  created_at TIMESTAMPTZ DEFAULT NOW(),
  updated_at TIMESTAMPTZ DEFAULT NOW()
);

ALTER TABLE public.waiting_list ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS "Authenticated users can read waiting_list" ON public.waiting_list;
CREATE POLICY "Authenticated users can read waiting_list"
  ON public.waiting_list FOR SELECT USING (auth.role() = 'authenticated');

DROP POLICY IF EXISTS "Authenticated users can insert waiting_list" ON public.waiting_list;
CREATE POLICY "Authenticated users can insert waiting_list"
  ON public.waiting_list FOR INSERT WITH CHECK (auth.role() = 'authenticated');

DROP POLICY IF EXISTS "Authenticated users can update waiting_list" ON public.waiting_list;
CREATE POLICY "Authenticated users can update waiting_list"
  ON public.waiting_list FOR UPDATE USING (auth.role() = 'authenticated');

DROP POLICY IF EXISTS "Authenticated users can delete waiting_list" ON public.waiting_list;
CREATE POLICY "Authenticated users can delete waiting_list"
  ON public.waiting_list FOR DELETE USING (auth.role() = 'authenticated');

DROP TRIGGER IF EXISTS update_waiting_list_updated_at ON public.waiting_list;
CREATE TRIGGER update_waiting_list_updated_at
  BEFORE UPDATE ON public.waiting_list
  FOR EACH ROW EXECUTE FUNCTION public.update_updated_at();
