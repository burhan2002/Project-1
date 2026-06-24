-- 1. Create the app_notifications table
CREATE TABLE IF NOT EXISTS public.app_notifications (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    recipient_user_id UUID NOT NULL, -- References auth.users(id) or app_users(id)
    classroom_id UUID REFERENCES public.classrooms(id) ON DELETE CASCADE,
    type TEXT NOT NULL, -- 'assignment', 'live_session', etc.
    title TEXT NOT NULL,
    body TEXT NOT NULL,
    data JSONB DEFAULT '{}'::jsonb,
    created_at TIMESTAMPTZ DEFAULT now(),
    read_at TIMESTAMPTZ
);

-- 2. Enable RLS
ALTER TABLE public.app_notifications ENABLE ROW LEVEL SECURITY;

-- 3. RLS Policies
DROP POLICY IF EXISTS "notifications_select" ON public.app_notifications;
CREATE POLICY "notifications_select"
    ON public.app_notifications
    FOR SELECT
    TO authenticated
    USING (auth.uid() = recipient_user_id);

DROP POLICY IF EXISTS "notifications_insert" ON public.app_notifications;
CREATE POLICY "notifications_insert"
    ON public.app_notifications
    FOR INSERT
    TO authenticated
    WITH CHECK (true); -- Teachers can insert for any student

DROP POLICY IF EXISTS "notifications_update" ON public.app_notifications;
CREATE POLICY "notifications_update"
    ON public.app_notifications
    FOR UPDATE
    TO authenticated
    USING (auth.uid() = recipient_user_id)
    WITH CHECK (auth.uid() = recipient_user_id);

-- 4. Enable Realtime for instant updates
-- Add the tables to the supabase_realtime publication
ALTER PUBLICATION supabase_realtime ADD TABLE public.app_notifications;
ALTER PUBLICATION supabase_realtime ADD TABLE public.homeworks;

-- 5. Helpful Index
CREATE INDEX IF NOT EXISTS app_notifications_recipient_idx ON public.app_notifications(recipient_user_id);
