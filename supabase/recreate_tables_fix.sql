-- 1. Safely remove any manual policies that are blocking the column update
DO $$ 
DECLARE
    pol record;
BEGIN
    FOR pol IN 
        SELECT policyname, tablename 
        FROM pg_policies 
        WHERE schemaname = 'public' 
        AND tablename IN ('homeworks', 'materials', 'notices')
    LOOP
        EXECUTE format('DROP POLICY IF EXISTS %I ON public.%I', pol.policyname, pol.tablename);
    END LOOP;
END $$;

-- 2. Fix Notices Table: Change authoremail from uuid to text
ALTER TABLE public.notices 
  ALTER COLUMN authoremail TYPE text USING authoremail::text;

-- 3. Fix Homeworks Table: Change assignedby from uuid to text
ALTER TABLE public.homeworks 
  ALTER COLUMN assignedby TYPE text USING assignedby::text;

-- Ensure Homeworks has the optional columns in case they were missed
ALTER TABLE public.homeworks
  ADD COLUMN IF NOT EXISTS instructions jsonb,
  ADD COLUMN IF NOT EXISTS attachments jsonb,
  ADD COLUMN IF NOT EXISTS deadline timestamp with time zone;

-- 4. Fix Materials Table: Change assignedby from uuid to text
ALTER TABLE public.materials 
  ALTER COLUMN assignedby TYPE text USING assignedby::text;

-- Ensure Materials has the optional columns in case they were missed
ALTER TABLE public.materials
  ADD COLUMN IF NOT EXISTS fileurl text;

-- 5. Recreate standard policies so the app works properly
ALTER TABLE public.notices ENABLE ROW LEVEL SECURITY;
CREATE POLICY "Allow all authenticated users to read notices" ON public.notices FOR SELECT TO authenticated USING (true);
CREATE POLICY "Allow all authenticated users to insert notices" ON public.notices FOR INSERT TO authenticated WITH CHECK (true);
CREATE POLICY "Allow all authenticated users to update notices" ON public.notices FOR UPDATE TO authenticated USING (true);
CREATE POLICY "Allow all authenticated users to delete notices" ON public.notices FOR DELETE TO authenticated USING (true);

ALTER TABLE public.homeworks ENABLE ROW LEVEL SECURITY;
CREATE POLICY "Allow all authenticated users to read homeworks" ON public.homeworks FOR SELECT TO authenticated USING (true);
CREATE POLICY "Allow all authenticated users to insert homeworks" ON public.homeworks FOR INSERT TO authenticated WITH CHECK (true);
CREATE POLICY "Allow all authenticated users to update homeworks" ON public.homeworks FOR UPDATE TO authenticated USING (true);
CREATE POLICY "Allow all authenticated users to delete homeworks" ON public.homeworks FOR DELETE TO authenticated USING (true);

ALTER TABLE public.materials ENABLE ROW LEVEL SECURITY;
CREATE POLICY "Allow all authenticated users to read materials" ON public.materials FOR SELECT TO authenticated USING (true);
CREATE POLICY "Allow all authenticated users to insert materials" ON public.materials FOR INSERT TO authenticated WITH CHECK (true);
CREATE POLICY "Allow all authenticated users to update materials" ON public.materials FOR UPDATE TO authenticated USING (true);
CREATE POLICY "Allow all authenticated users to delete materials" ON public.materials FOR DELETE TO authenticated USING (true);
