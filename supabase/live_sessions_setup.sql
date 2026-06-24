-- ============================================================
--  Live Sessions Table — Refreshed for Agora
-- ============================================================

-- 1. Create the live_sessions table if it doesn't exist
CREATE TABLE IF NOT EXISTS public.live_sessions (
    id            UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    classroom_id  UUID NOT NULL REFERENCES public.classrooms(id) ON DELETE CASCADE,
    room_name     TEXT NOT NULL,
    started_by    TEXT NOT NULL,          -- teacher email
    is_active     BOOLEAN NOT NULL DEFAULT true,
    started_at    TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    ended_at      TIMESTAMPTZ
);

-- 2. Index for fast active-session lookups
CREATE INDEX IF NOT EXISTS idx_live_sessions_classroom_active
    ON public.live_sessions (classroom_id, is_active);

-- 3. Enable Row Level Security
ALTER TABLE public.live_sessions ENABLE ROW LEVEL SECURITY;

-- 4. RLS Policies (Clean up old ones first)
DROP POLICY IF EXISTS "live_sessions_select" ON public.live_sessions;
CREATE POLICY "live_sessions_select"
    ON public.live_sessions
    FOR SELECT
    TO authenticated
    USING (true);

DROP POLICY IF EXISTS "live_sessions_insert" ON public.live_sessions;
CREATE POLICY "live_sessions_insert"
    ON public.live_sessions
    FOR INSERT
    TO authenticated
    WITH CHECK (true);

DROP POLICY IF EXISTS "live_sessions_update" ON public.live_sessions;
CREATE POLICY "live_sessions_update"
    ON public.live_sessions
    FOR UPDATE
    TO authenticated
    USING (true)
    WITH CHECK (true);

-- 5. Enable Realtime for instant student notifications
-- Check if it's already in the publication to avoid errors
DO $$ 
BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_publication_tables WHERE tablename = 'live_sessions' AND pubname = 'supabase_realtime') THEN
    ALTER PUBLICATION supabase_realtime ADD TABLE public.live_sessions;
  END IF;
END $$;
