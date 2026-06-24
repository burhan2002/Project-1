-- Fix for attendance_sessions and attendance_entries RLS policies
-- Uses role check in classroom_members instead of email comparison to avoid any email mismatch / JWT claim issues.

-- 1. Drop existing policies on attendance_sessions
DROP POLICY IF EXISTS "attendance_sessions_insert_owner" ON public.attendance_sessions;
DROP POLICY IF EXISTS "attendance_sessions_update_owner" ON public.attendance_sessions;
DROP POLICY IF EXISTS "attendance_sessions_delete_owner" ON public.attendance_sessions;
DROP POLICY IF EXISTS "attendance_sessions_select_members" ON public.attendance_sessions;
DROP POLICY IF EXISTS "attendance_sessions_auth_all" ON public.attendance_sessions;

-- 2. Drop existing policies on attendance_entries
DROP POLICY IF EXISTS "attendance_entries_insert_policy" ON public.attendance_entries;
DROP POLICY IF EXISTS "attendance_entries_update_policy" ON public.attendance_entries;
DROP POLICY IF EXISTS "attendance_entries_delete_policy" ON public.attendance_entries;
DROP POLICY IF EXISTS "attendance_entries_select_policy" ON public.attendance_entries;
DROP POLICY IF EXISTS "attendance_entries_auth_all" ON public.attendance_entries;

-- 3. Create new robust policies for attendance_sessions
-- Allow all enrolled classroom members (teachers and students) and the classroom owner to view sessions
CREATE POLICY "attendance_sessions_select_members" ON public.attendance_sessions
  FOR SELECT TO authenticated USING (
    EXISTS (
      SELECT 1 FROM public.classroom_members m 
      WHERE m.classroom_id = attendance_sessions.classroom_id 
        AND m.user_id = auth.uid()
    ) OR EXISTS (
      SELECT 1 FROM public.classrooms c
      LEFT JOIN public.app_users u ON u.id = auth.uid()
      WHERE c.id = attendance_sessions.classroom_id
        AND (
          lower(c.owneremail) = lower(u.email)
          OR lower(c.owneremail) = lower(coalesce(auth.jwt() ->> 'email', ''))
        )
    )
  );

-- Allow only teachers and the classroom owner to manage sessions
CREATE POLICY "attendance_sessions_insert_teacher" ON public.attendance_sessions
  FOR INSERT TO authenticated WITH CHECK (
    EXISTS (
      SELECT 1 FROM public.classroom_members m
      WHERE m.classroom_id = attendance_sessions.classroom_id
        AND m.user_id = auth.uid()
        AND m.role = 'teacher'
    ) OR EXISTS (
      SELECT 1 FROM public.classrooms c
      LEFT JOIN public.app_users u ON u.id = auth.uid()
      WHERE c.id = attendance_sessions.classroom_id
        AND (
          lower(c.owneremail) = lower(u.email)
          OR lower(c.owneremail) = lower(coalesce(auth.jwt() ->> 'email', ''))
        )
    )
  );

CREATE POLICY "attendance_sessions_update_teacher" ON public.attendance_sessions
  FOR UPDATE TO authenticated USING (
    EXISTS (
      SELECT 1 FROM public.classroom_members m
      WHERE m.classroom_id = attendance_sessions.classroom_id
        AND m.user_id = auth.uid()
        AND m.role = 'teacher'
    ) OR EXISTS (
      SELECT 1 FROM public.classrooms c
      LEFT JOIN public.app_users u ON u.id = auth.uid()
      WHERE c.id = attendance_sessions.classroom_id
        AND (
          lower(c.owneremail) = lower(u.email)
          OR lower(c.owneremail) = lower(coalesce(auth.jwt() ->> 'email', ''))
        )
    )
  ) WITH CHECK (
    EXISTS (
      SELECT 1 FROM public.classroom_members m
      WHERE m.classroom_id = attendance_sessions.classroom_id
        AND m.user_id = auth.uid()
        AND m.role = 'teacher'
    ) OR EXISTS (
      SELECT 1 FROM public.classrooms c
      LEFT JOIN public.app_users u ON u.id = auth.uid()
      WHERE c.id = attendance_sessions.classroom_id
        AND (
          lower(c.owneremail) = lower(u.email)
          OR lower(c.owneremail) = lower(coalesce(auth.jwt() ->> 'email', ''))
        )
    )
  );

CREATE POLICY "attendance_sessions_delete_teacher" ON public.attendance_sessions
  FOR DELETE TO authenticated USING (
    EXISTS (
      SELECT 1 FROM public.classroom_members m
      WHERE m.classroom_id = attendance_sessions.classroom_id
        AND m.user_id = auth.uid()
        AND m.role = 'teacher'
    ) OR EXISTS (
      SELECT 1 FROM public.classrooms c
      LEFT JOIN public.app_users u ON u.id = auth.uid()
      WHERE c.id = attendance_sessions.classroom_id
        AND (
          lower(c.owneremail) = lower(u.email)
          OR lower(c.owneremail) = lower(coalesce(auth.jwt() ->> 'email', ''))
        )
    )
  );

-- 4. Create new robust policies for attendance_entries
-- Allow students to view their own entries, and teachers/owners to view all entries in their classrooms
CREATE POLICY "attendance_entries_select_policy" ON public.attendance_entries
  FOR SELECT TO authenticated USING (
    auth.uid() = student_user_id 
    OR EXISTS (
      SELECT 1 FROM public.attendance_sessions s
      JOIN public.classroom_members m ON m.classroom_id = s.classroom_id
      WHERE s.id = attendance_entries.session_id 
        AND m.user_id = auth.uid()
        AND m.role = 'teacher'
    ) OR EXISTS (
      SELECT 1 FROM public.attendance_sessions s
      JOIN public.classrooms c ON c.id = s.classroom_id
      LEFT JOIN public.app_users u ON u.id = auth.uid()
      WHERE s.id = attendance_entries.session_id 
        AND (
          lower(c.owneremail) = lower(u.email)
          OR lower(c.owneremail) = lower(coalesce(auth.jwt() ->> 'email', ''))
        )
    )
  );

-- Allow only teachers and classroom owners to manage entries
CREATE POLICY "attendance_entries_insert_teacher" ON public.attendance_entries
  FOR INSERT TO authenticated WITH CHECK (
    EXISTS (
      SELECT 1 FROM public.attendance_sessions s
      JOIN public.classroom_members m ON m.classroom_id = s.classroom_id
      WHERE s.id = attendance_entries.session_id
        AND m.user_id = auth.uid()
        AND m.role = 'teacher'
    ) OR EXISTS (
      SELECT 1 FROM public.attendance_sessions s
      JOIN public.classrooms c ON c.id = s.classroom_id
      LEFT JOIN public.app_users u ON u.id = auth.uid()
      WHERE s.id = attendance_entries.session_id 
        AND (
          lower(c.owneremail) = lower(u.email)
          OR lower(c.owneremail) = lower(coalesce(auth.jwt() ->> 'email', ''))
        )
    )
  );

CREATE POLICY "attendance_entries_update_teacher" ON public.attendance_entries
  FOR UPDATE TO authenticated USING (
    EXISTS (
      SELECT 1 FROM public.attendance_sessions s
      JOIN public.classroom_members m ON m.classroom_id = s.classroom_id
      WHERE s.id = attendance_entries.session_id
        AND m.user_id = auth.uid()
        AND m.role = 'teacher'
    ) OR EXISTS (
      SELECT 1 FROM public.attendance_sessions s
      JOIN public.classrooms c ON c.id = s.classroom_id
      LEFT JOIN public.app_users u ON u.id = auth.uid()
      WHERE s.id = attendance_entries.session_id 
        AND (
          lower(c.owneremail) = lower(u.email)
          OR lower(c.owneremail) = lower(coalesce(auth.jwt() ->> 'email', ''))
        )
    )
  ) WITH CHECK (
    EXISTS (
      SELECT 1 FROM public.attendance_sessions s
      JOIN public.classroom_members m ON m.classroom_id = s.classroom_id
      WHERE s.id = attendance_entries.session_id
        AND m.user_id = auth.uid()
        AND m.role = 'teacher'
    ) OR EXISTS (
      SELECT 1 FROM public.attendance_sessions s
      JOIN public.classrooms c ON c.id = s.classroom_id
      LEFT JOIN public.app_users u ON u.id = auth.uid()
      WHERE s.id = attendance_entries.session_id 
        AND (
          lower(c.owneremail) = lower(u.email)
          OR lower(c.owneremail) = lower(coalesce(auth.jwt() ->> 'email', ''))
        )
    )
  );

CREATE POLICY "attendance_entries_delete_teacher" ON public.attendance_entries
  FOR DELETE TO authenticated USING (
    EXISTS (
      SELECT 1 FROM public.attendance_sessions s
      JOIN public.classroom_members m ON m.classroom_id = s.classroom_id
      WHERE s.id = attendance_entries.session_id
        AND m.user_id = auth.uid()
        AND m.role = 'teacher'
    ) OR EXISTS (
      SELECT 1 FROM public.attendance_sessions s
      JOIN public.classrooms c ON c.id = s.classroom_id
      LEFT JOIN public.app_users u ON u.id = auth.uid()
      WHERE s.id = attendance_entries.session_id 
        AND (
          lower(c.owneremail) = lower(u.email)
          OR lower(c.owneremail) = lower(coalesce(auth.jwt() ->> 'email', ''))
        )
    )
  );
