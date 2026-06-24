-- 1. Create the ai_chat_messages table
CREATE TABLE IF NOT EXISTS public.ai_chat_messages (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    user_id UUID NOT NULL, -- References auth.users(id)
    role TEXT NOT NULL CHECK (role IN ('user', 'model')),
    content TEXT NOT NULL,
    has_image BOOLEAN DEFAULT false,
    created_at TIMESTAMPTZ DEFAULT now()
);

-- 2. Enable RLS
ALTER TABLE public.ai_chat_messages ENABLE ROW LEVEL SECURITY;

-- 3. RLS Policies
DROP POLICY IF EXISTS "chat_messages_select" ON public.ai_chat_messages;
CREATE POLICY "chat_messages_select"
    ON public.ai_chat_messages
    FOR SELECT
    TO authenticated
    USING (auth.uid() = user_id);

DROP POLICY IF EXISTS "chat_messages_insert" ON public.ai_chat_messages;
CREATE POLICY "chat_messages_insert"
    ON public.ai_chat_messages
    FOR INSERT
    TO authenticated
    WITH CHECK (auth.uid() = user_id);

DROP POLICY IF EXISTS "chat_messages_delete" ON public.ai_chat_messages;
CREATE POLICY "chat_messages_delete"
    ON public.ai_chat_messages
    FOR DELETE
    TO authenticated
    USING (auth.uid() = user_id);

-- 4. Helpful Index for fast loading
CREATE INDEX IF NOT EXISTS ai_chat_messages_user_idx ON public.ai_chat_messages(user_id, created_at);
