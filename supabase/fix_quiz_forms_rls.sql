-- ============================================================================
-- REVISED FULL FIX FOR QUIZ TABLES RLS POLICIES
-- Uses auth.jwt() and public.app_users table (which has full permissions for authenticated users)
-- and falls back to teacher membership checking (classroom_members with role='teacher').
-- Does NOT query auth.users directly to avoid permission errors.
-- Run this script in your Supabase SQL Editor.
-- ============================================================================

-- --- 1. QUIZ FORMS POLICIES ---
drop policy if exists "quiz_forms_select_policy" on public.quiz_forms;
drop policy if exists "quiz_forms_insert_policy" on public.quiz_forms;
drop policy if exists "quiz_forms_update_policy" on public.quiz_forms;
drop policy if exists "quiz_forms_delete_policy" on public.quiz_forms;

create policy "quiz_forms_select_policy" on public.quiz_forms
  for select to authenticated using (
    exists (
      select 1 from public.classrooms c 
      where c.id = classroom_id 
        and (
          lower(c.owneremail) = lower(coalesce(auth.jwt() ->> 'email', ''))
          or lower(c.owneremail) = lower(coalesce((select email from public.app_users where id = auth.uid()), ''))
        )
    )
    or exists (
      select 1 from public.classroom_members m
      where m.classroom_id = classroom_id and m.user_id = auth.uid() and m.role = 'teacher'
    )
    or (
      is_published = true and exists (
        select 1 from public.classroom_members m 
        where m.classroom_id = classroom_id and m.user_id = auth.uid()
      )
    )
  );

create policy "quiz_forms_insert_policy" on public.quiz_forms
  for insert to authenticated with check (
    exists (
      select 1 from public.classrooms c 
      where c.id = classroom_id 
        and (
          lower(c.owneremail) = lower(coalesce(auth.jwt() ->> 'email', ''))
          or lower(c.owneremail) = lower(coalesce((select email from public.app_users where id = auth.uid()), ''))
        )
    )
    or exists (
      select 1 from public.classroom_members m
      where m.classroom_id = classroom_id and m.user_id = auth.uid() and m.role = 'teacher'
    )
  );

create policy "quiz_forms_update_policy" on public.quiz_forms
  for update to authenticated 
  using (
    exists (
      select 1 from public.classrooms c 
      where c.id = classroom_id 
        and (
          lower(c.owneremail) = lower(coalesce(auth.jwt() ->> 'email', ''))
          or lower(c.owneremail) = lower(coalesce((select email from public.app_users where id = auth.uid()), ''))
        )
    )
    or exists (
      select 1 from public.classroom_members m
      where m.classroom_id = classroom_id and m.user_id = auth.uid() and m.role = 'teacher'
    )
  ) with check (
    exists (
      select 1 from public.classrooms c 
      where c.id = classroom_id 
        and (
          lower(c.owneremail) = lower(coalesce(auth.jwt() ->> 'email', ''))
          or lower(c.owneremail) = lower(coalesce((select email from public.app_users where id = auth.uid()), ''))
        )
    )
    or exists (
      select 1 from public.classroom_members m
      where m.classroom_id = classroom_id and m.user_id = auth.uid() and m.role = 'teacher'
    )
  );

create policy "quiz_forms_delete_policy" on public.quiz_forms
  for delete to authenticated using (
    exists (
      select 1 from public.classrooms c 
      where c.id = classroom_id 
        and (
          lower(c.owneremail) = lower(coalesce(auth.jwt() ->> 'email', ''))
          or lower(c.owneremail) = lower(coalesce((select email from public.app_users where id = auth.uid()), ''))
        )
    )
    or exists (
      select 1 from public.classroom_members m
      where m.classroom_id = classroom_id and m.user_id = auth.uid() and m.role = 'teacher'
    )
  );


-- --- 2. QUIZ QUESTIONS POLICIES ---
drop policy if exists "quiz_questions_select_policy" on public.quiz_questions;
drop policy if exists "quiz_questions_insert_policy" on public.quiz_questions;
drop policy if exists "quiz_questions_update_policy" on public.quiz_questions;
drop policy if exists "quiz_questions_delete_policy" on public.quiz_questions;

create policy "quiz_questions_select_policy" on public.quiz_questions
  for select to authenticated using (
    exists (
      select 1 from public.quiz_forms f
      join public.classroom_members m on m.classroom_id = f.classroom_id
      where f.id = quiz_id and m.user_id = auth.uid()
    )
  );

create policy "quiz_questions_insert_policy" on public.quiz_questions
  for insert to authenticated with check (
    exists (
      select 1 from public.quiz_forms f
      join public.classrooms c on c.id = f.classroom_id
      where f.id = quiz_id 
        and (
          lower(c.owneremail) = lower(coalesce(auth.jwt() ->> 'email', ''))
          or lower(c.owneremail) = lower(coalesce((select email from public.app_users where id = auth.uid()), ''))
        )
    )
    or exists (
      select 1 from public.quiz_forms f
      join public.classroom_members m on m.classroom_id = f.classroom_id
      where f.id = quiz_id and m.user_id = auth.uid() and m.role = 'teacher'
    )
  );

create policy "quiz_questions_update_policy" on public.quiz_questions
  for update to authenticated 
  using (
    exists (
      select 1 from public.quiz_forms f
      join public.classrooms c on c.id = f.classroom_id
      where f.id = quiz_id 
        and (
          lower(c.owneremail) = lower(coalesce(auth.jwt() ->> 'email', ''))
          or lower(c.owneremail) = lower(coalesce((select email from public.app_users where id = auth.uid()), ''))
        )
    )
    or exists (
      select 1 from public.quiz_forms f
      join public.classroom_members m on m.classroom_id = f.classroom_id
      where f.id = quiz_id and m.user_id = auth.uid() and m.role = 'teacher'
    )
  ) with check (
    exists (
      select 1 from public.quiz_forms f
      join public.classrooms c on c.id = f.classroom_id
      where f.id = quiz_id 
        and (
          lower(c.owneremail) = lower(coalesce(auth.jwt() ->> 'email', ''))
          or lower(c.owneremail) = lower(coalesce((select email from public.app_users where id = auth.uid()), ''))
        )
    )
    or exists (
      select 1 from public.quiz_forms f
      join public.classroom_members m on m.classroom_id = f.classroom_id
      where f.id = quiz_id and m.user_id = auth.uid() and m.role = 'teacher'
    )
  );

create policy "quiz_questions_delete_policy" on public.quiz_questions
  for delete to authenticated using (
    exists (
      select 1 from public.quiz_forms f
      join public.classrooms c on c.id = f.classroom_id
      where f.id = quiz_id 
        and (
          lower(c.owneremail) = lower(coalesce(auth.jwt() ->> 'email', ''))
          or lower(c.owneremail) = lower(coalesce((select email from public.app_users where id = auth.uid()), ''))
        )
    )
    or exists (
      select 1 from public.quiz_forms f
      join public.classroom_members m on m.classroom_id = f.classroom_id
      where f.id = quiz_id and m.user_id = auth.uid() and m.role = 'teacher'
    )
  );


-- --- 3. QUIZ OPTIONS POLICIES ---
drop policy if exists "quiz_options_select_policy" on public.quiz_options;
drop policy if exists "quiz_options_insert_policy" on public.quiz_options;
drop policy if exists "quiz_options_update_policy" on public.quiz_options;
drop policy if exists "quiz_options_delete_policy" on public.quiz_options;

create policy "quiz_options_select_policy" on public.quiz_options
  for select to authenticated using (
    exists (
      select 1 from public.quiz_questions q
      join public.quiz_forms f on f.id = q.quiz_id
      join public.classroom_members m on m.classroom_id = f.classroom_id
      where q.id = question_id and m.user_id = auth.uid()
    )
  );

create policy "quiz_options_insert_policy" on public.quiz_options
  for insert to authenticated with check (
    exists (
      select 1 from public.quiz_questions q
      join public.quiz_forms f on f.id = q.quiz_id
      join public.classrooms c on c.id = f.classroom_id
      where q.id = question_id 
        and (
          lower(c.owneremail) = lower(coalesce(auth.jwt() ->> 'email', ''))
          or lower(c.owneremail) = lower(coalesce((select email from public.app_users where id = auth.uid()), ''))
        )
    )
    or exists (
      select 1 from public.quiz_questions q
      join public.quiz_forms f on f.id = q.quiz_id
      join public.classroom_members m on m.classroom_id = f.classroom_id
      where q.id = question_id and m.user_id = auth.uid() and m.role = 'teacher'
    )
  );

create policy "quiz_options_update_policy" on public.quiz_options
  for update to authenticated 
  using (
    exists (
      select 1 from public.quiz_questions q
      join public.quiz_forms f on f.id = q.quiz_id
      join public.classrooms c on c.id = f.classroom_id
      where q.id = question_id 
        and (
          lower(c.owneremail) = lower(coalesce(auth.jwt() ->> 'email', ''))
          or lower(c.owneremail) = lower(coalesce((select email from public.app_users where id = auth.uid()), ''))
        )
    )
    or exists (
      select 1 from public.quiz_questions q
      join public.quiz_forms f on f.id = q.quiz_id
      join public.classroom_members m on m.classroom_id = f.classroom_id
      where q.id = question_id and m.user_id = auth.uid() and m.role = 'teacher'
    )
  ) with check (
    exists (
      select 1 from public.quiz_questions q
      join public.quiz_forms f on f.id = q.quiz_id
      join public.classrooms c on c.id = f.classroom_id
      where q.id = question_id 
        and (
          lower(c.owneremail) = lower(coalesce(auth.jwt() ->> 'email', ''))
          or lower(c.owneremail) = lower(coalesce((select email from public.app_users where id = auth.uid()), ''))
        )
    )
    or exists (
      select 1 from public.quiz_questions q
      join public.quiz_forms f on f.id = q.quiz_id
      join public.classroom_members m on m.classroom_id = f.classroom_id
      where q.id = question_id and m.user_id = auth.uid() and m.role = 'teacher'
    )
  );

create policy "quiz_options_delete_policy" on public.quiz_options
  for delete to authenticated using (
    exists (
      select 1 from public.quiz_questions q
      join public.quiz_forms f on f.id = q.quiz_id
      join public.classrooms c on c.id = f.classroom_id
      where q.id = question_id 
        and (
          lower(c.owneremail) = lower(coalesce(auth.jwt() ->> 'email', ''))
          or lower(c.owneremail) = lower(coalesce((select email from public.app_users where id = auth.uid()), ''))
        )
    )
    or exists (
      select 1 from public.quiz_questions q
      join public.quiz_forms f on f.id = q.quiz_id
      join public.classroom_members m on m.classroom_id = f.classroom_id
      where q.id = question_id and m.user_id = auth.uid() and m.role = 'teacher'
    )
  );


-- --- 4. QUIZ ATTEMPTS POLICIES ---
drop policy if exists "quiz_attempts_select_policy" on public.quiz_attempts;

create policy "quiz_attempts_select_policy" on public.quiz_attempts
  for select to authenticated using (
    student_user_id = auth.uid() 
    or exists (
      select 1 from public.quiz_forms f
      join public.classrooms c on c.id = f.classroom_id
      where f.id = quiz_id 
        and (
          lower(c.owneremail) = lower(coalesce(auth.jwt() ->> 'email', ''))
          or lower(c.owneremail) = lower(coalesce((select email from public.app_users where id = auth.uid()), ''))
        )
    )
    or exists (
      select 1 from public.quiz_forms f
      join public.classroom_members m on m.classroom_id = f.classroom_id
      where f.id = quiz_id and m.user_id = auth.uid() and m.role = 'teacher'
    )
  );
