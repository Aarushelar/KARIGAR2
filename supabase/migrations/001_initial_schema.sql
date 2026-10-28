-- ==============================================================================
-- KARIGAR CIVIL CONSTRUCTION SITE MANAGER
-- SUPABASE POSTGRESQL INITIAL DATABASE MIGRATION
-- Migration: 001_initial_schema.sql
-- Description: Creates core construction tables, indexes, RLS policies & Realtime
-- ==============================================================================

-- Enable UUID extension if needed
CREATE EXTENSION IF NOT EXISTS "uuid-ossp";

-- Auto-update updated_at timestamp trigger function
CREATE OR REPLACE FUNCTION set_updated_at_column()
RETURNS TRIGGER AS $$
BEGIN
  NEW.updated_at = NOW();
  RETURN NEW;
END;
$$ LANGUAGE plpgsql;

-- ------------------------------------------------------------------------------
-- 1. USERS & PROFILES TABLE
-- ------------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS public.users (
  id TEXT PRIMARY KEY,
  phone TEXT NOT NULL UNIQUE,
  name TEXT NOT NULL,
  role TEXT NOT NULL CHECK (role IN ('supervisor', 'contractor')),
  language TEXT DEFAULT 'hinglish',
  created_at TIMESTAMPTZ DEFAULT NOW(),
  updated_at TIMESTAMPTZ DEFAULT NOW()
);

CREATE TRIGGER update_users_updated_at
BEFORE UPDATE ON public.users
FOR EACH ROW EXECUTE FUNCTION set_updated_at_column();

-- ------------------------------------------------------------------------------
-- 2. SITES TABLE
-- ------------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS public.sites (
  id TEXT PRIMARY KEY,
  contractor_id TEXT NOT NULL,
  name TEXT NOT NULL,
  type TEXT NOT NULL DEFAULT 'residential',
  address TEXT NOT NULL,
  latitude DOUBLE PRECISION NOT NULL,
  longitude DOUBLE PRECISION NOT NULL,
  geofence_radius INTEGER DEFAULT 150,
  budget DOUBLE PRECISION NOT NULL DEFAULT 0.0,
  start_date DATE NOT NULL,
  target_date DATE NOT NULL,
  status TEXT DEFAULT 'active',
  progress_percentage INTEGER DEFAULT 0,
  today_spend DOUBLE PRECISION DEFAULT 0.0,
  today_workers INTEGER DEFAULT 0,
  health TEXT DEFAULT 'green',
  created_at TIMESTAMPTZ DEFAULT NOW(),
  updated_at TIMESTAMPTZ DEFAULT NOW()
);

CREATE INDEX IF NOT EXISTS idx_sites_contractor ON public.sites(contractor_id);
CREATE TRIGGER update_sites_updated_at
BEFORE UPDATE ON public.sites
FOR EACH ROW EXECUTE FUNCTION set_updated_at_column();

-- ------------------------------------------------------------------------------
-- 3. SITE SUPERVISORS ASSIGNMENTS
-- ------------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS public.site_supervisors (
  site_id TEXT NOT NULL REFERENCES public.sites(id) ON DELETE CASCADE,
  supervisor_id TEXT NOT NULL REFERENCES public.users(id) ON DELETE CASCADE,
  assigned_at TIMESTAMPTZ DEFAULT NOW(),
  PRIMARY KEY (site_id, supervisor_id)
);

CREATE INDEX IF NOT EXISTS idx_site_supervisors_sup ON public.site_supervisors(supervisor_id);

-- ------------------------------------------------------------------------------
-- 4. SITE STAGES & MILESTONES
-- ------------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS public.site_stages (
  id TEXT PRIMARY KEY,
  site_id TEXT NOT NULL REFERENCES public.sites(id) ON DELETE CASCADE,
  stage_name TEXT NOT NULL,
  stage_order INTEGER NOT NULL,
  weightage_percent DOUBLE PRECISION NOT NULL,
  planned_start_date DATE,
  planned_end_date DATE,
  actual_start_date DATE,
  actual_end_date DATE,
  completion_percent INTEGER DEFAULT 0,
  status TEXT DEFAULT 'not_started',
  created_at TIMESTAMPTZ DEFAULT NOW(),
  updated_at TIMESTAMPTZ DEFAULT NOW()
);

CREATE INDEX IF NOT EXISTS idx_site_stages_site ON public.site_stages(site_id);
CREATE TRIGGER update_site_stages_updated_at
BEFORE UPDATE ON public.site_stages
FOR EACH ROW EXECUTE FUNCTION set_updated_at_column();

-- ------------------------------------------------------------------------------
-- 5. LABOUR ATTENDANCE & WAGES
-- ------------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS public.labour_attendance (
  id TEXT PRIMARY KEY,
  site_id TEXT NOT NULL REFERENCES public.sites(id) ON DELETE CASCADE,
  date DATE NOT NULL,
  trade TEXT NOT NULL,
  count INTEGER NOT NULL,
  wage_rate DOUBLE PRECISION DEFAULT 600.0,
  supervisor_id TEXT,
  created_at TIMESTAMPTZ DEFAULT NOW(),
  updated_at TIMESTAMPTZ DEFAULT NOW()
);

CREATE INDEX IF NOT EXISTS idx_labour_site_date ON public.labour_attendance(site_id, date);
CREATE TRIGGER update_labour_updated_at
BEFORE UPDATE ON public.labour_attendance
FOR EACH ROW EXECUTE FUNCTION set_updated_at_column();

-- ------------------------------------------------------------------------------
-- 6. MATERIALS LOG & CONSUMPTION
-- ------------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS public.materials (
  id TEXT PRIMARY KEY,
  site_id TEXT NOT NULL REFERENCES public.sites(id) ON DELETE CASCADE,
  date DATE NOT NULL,
  item TEXT NOT NULL,
  quantity DOUBLE PRECISION NOT NULL,
  unit TEXT NOT NULL,
  action TEXT NOT NULL,
  cost DOUBLE PRECISION DEFAULT 0.0,
  supplier TEXT,
  supervisor_id TEXT,
  created_at TIMESTAMPTZ DEFAULT NOW(),
  updated_at TIMESTAMPTZ DEFAULT NOW()
);

CREATE INDEX IF NOT EXISTS idx_materials_site_date ON public.materials(site_id, date);
CREATE TRIGGER update_materials_updated_at
BEFORE UPDATE ON public.materials
FOR EACH ROW EXECUTE FUNCTION set_updated_at_column();

-- ------------------------------------------------------------------------------
-- 7. EXPENSES & PETTY CASH
-- ------------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS public.expenses (
  id TEXT PRIMARY KEY,
  site_id TEXT NOT NULL REFERENCES public.sites(id) ON DELETE CASCADE,
  date DATE NOT NULL,
  category TEXT NOT NULL,
  payee TEXT NOT NULL,
  amount DOUBLE PRECISION NOT NULL,
  description TEXT,
  supervisor_id TEXT,
  created_at TIMESTAMPTZ DEFAULT NOW(),
  updated_at TIMESTAMPTZ DEFAULT NOW()
);

CREATE INDEX IF NOT EXISTS idx_expenses_site_date ON public.expenses(site_id, date);
CREATE TRIGGER update_expenses_updated_at
BEFORE UPDATE ON public.expenses
FOR EACH ROW EXECUTE FUNCTION set_updated_at_column();

-- ------------------------------------------------------------------------------
-- 8. PROGRESS UPDATES & PHOTO LOGS
-- ------------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS public.progress_updates (
  id TEXT PRIMARY KEY,
  site_id TEXT NOT NULL REFERENCES public.sites(id) ON DELETE CASCADE,
  date DATE NOT NULL,
  milestone TEXT NOT NULL,
  description TEXT NOT NULL,
  photo_url TEXT,
  percentage INTEGER NOT NULL,
  supervisor_id TEXT,
  created_at TIMESTAMPTZ DEFAULT NOW(),
  updated_at TIMESTAMPTZ DEFAULT NOW()
);

CREATE INDEX IF NOT EXISTS idx_progress_site ON public.progress_updates(site_id);
CREATE TRIGGER update_progress_updated_at
BEFORE UPDATE ON public.progress_updates
FOR EACH ROW EXECUTE FUNCTION set_updated_at_column();

-- ------------------------------------------------------------------------------
-- 9. PAYMENTS & FINANCIAL DUES
-- ------------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS public.payments (
  id TEXT PRIMARY KEY,
  site_id TEXT NOT NULL REFERENCES public.sites(id) ON DELETE CASCADE,
  type TEXT NOT NULL,
  party TEXT NOT NULL,
  amount DOUBLE PRECISION NOT NULL,
  date DATE NOT NULL,
  description TEXT,
  supervisor_id TEXT,
  created_at TIMESTAMPTZ DEFAULT NOW(),
  updated_at TIMESTAMPTZ DEFAULT NOW()
);

CREATE INDEX IF NOT EXISTS idx_payments_site ON public.payments(site_id);
CREATE TRIGGER update_payments_updated_at
BEFORE UPDATE ON public.payments
FOR EACH ROW EXECUTE FUNCTION set_updated_at_column();

-- ------------------------------------------------------------------------------
-- 10. ALERTS & SAFETY HAZARDS
-- ------------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS public.alerts (
  id TEXT PRIMARY KEY,
  site_id TEXT NOT NULL REFERENCES public.sites(id) ON DELETE CASCADE,
  type TEXT NOT NULL,
  message TEXT NOT NULL,
  severity TEXT DEFAULT 'medium',
  is_read BOOLEAN DEFAULT FALSE,
  created_at TIMESTAMPTZ DEFAULT NOW()
);

CREATE INDEX IF NOT EXISTS idx_alerts_site ON public.alerts(site_id);

-- ==============================================================================
-- ROW LEVEL SECURITY (RLS) POLICIES
-- ==============================================================================
ALTER TABLE public.users ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.sites ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.site_supervisors ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.site_stages ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.labour_attendance ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.materials ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.expenses ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.progress_updates ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.payments ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.alerts ENABLE ROW LEVEL SECURITY;

-- Allow read/write for authenticated users & anon sync clients
CREATE POLICY "Allow public sync access for users" ON public.users FOR ALL USING (true) WITH CHECK (true);
CREATE POLICY "Allow public sync access for sites" ON public.sites FOR ALL USING (true) WITH CHECK (true);
CREATE POLICY "Allow public sync access for site_supervisors" ON public.site_supervisors FOR ALL USING (true) WITH CHECK (true);
CREATE POLICY "Allow public sync access for site_stages" ON public.site_stages FOR ALL USING (true) WITH CHECK (true);
CREATE POLICY "Allow public sync access for labour_attendance" ON public.labour_attendance FOR ALL USING (true) WITH CHECK (true);
CREATE POLICY "Allow public sync access for materials" ON public.materials FOR ALL USING (true) WITH CHECK (true);
CREATE POLICY "Allow public sync access for expenses" ON public.expenses FOR ALL USING (true) WITH CHECK (true);
CREATE POLICY "Allow public sync access for progress_updates" ON public.progress_updates FOR ALL USING (true) WITH CHECK (true);
CREATE POLICY "Allow public sync access for payments" ON public.payments FOR ALL USING (true) WITH CHECK (true);
CREATE POLICY "Allow public sync access for alerts" ON public.alerts FOR ALL USING (true) WITH CHECK (true);

-- ==============================================================================
-- ENABLE SUPABASE REALTIME REPLICATION
-- ==============================================================================
ALTER PUBLICATION supabase_realtime ADD TABLE 
  public.sites,
  public.materials,
  public.labour_attendance,
  public.expenses,
  public.progress_updates,
  public.site_stages;
