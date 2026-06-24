-- ============================================================================
-- Sync Classroom Owners to classroom_members Table
-- Run this in your Supabase SQL Editor to fix any existing classrooms.
-- ============================================================================

INSERT INTO public.classroom_members (user_id, classroom_id, role, joined_at)
SELECT u.id, c.id, 'teacher', c.createdat
FROM public.classrooms c
JOIN public.app_users u ON lower(c.owneremail) = lower(u.email)
ON CONFLICT (user_id, classroom_id) DO UPDATE 
SET role = 'teacher';

-- Optional: Verify the result
-- SELECT c.name as class_name, u.email as owner_email, cm.role
-- FROM public.classrooms c
-- JOIN public.app_users u ON lower(c.owneremail) = lower(u.email)
-- LEFT JOIN public.classroom_members cm ON cm.classroom_id = c.id AND cm.user_id = u.id;
