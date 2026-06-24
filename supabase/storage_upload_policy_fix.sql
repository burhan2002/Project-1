-- ============================================================
-- STORAGE POLICY FIX: Enable teacher & student file uploads
-- Run this in your Supabase Dashboard → SQL Editor
-- ============================================================

-- 1. Create the 'submissions' bucket if it doesn't exist yet
--    (set public = true so uploaded files can be viewed via public URL)
insert into storage.buckets (id, name, public)
values ('submissions', 'submissions', true)
on conflict (id) do update set public = true;

-- ============================================================
-- 2. DROP old conflicting policies (safe to re-run)
-- ============================================================
drop policy if exists "Allow authenticated uploads"        on storage.objects;
drop policy if exists "Allow authenticated reads"          on storage.objects;
drop policy if exists "Allow authenticated deletes"        on storage.objects;
drop policy if exists "Teachers can upload materials"      on storage.objects;
drop policy if exists "Students can upload submissions"    on storage.objects;
drop policy if exists "Anyone can read submissions bucket" on storage.objects;
drop policy if exists "Owners can delete their files"      on storage.objects;

-- ============================================================
-- 3. Allow ANY authenticated user to upload into 'submissions'
--    (covers both teachers uploading materials and students
--     uploading homework documents)
-- ============================================================
create policy "Allow authenticated uploads"
  on storage.objects
  for insert
  to authenticated
  with check (bucket_id = 'submissions');

-- ============================================================
-- 4. Allow ANY authenticated user to read files
--    (teachers viewing student uploads, students viewing materials)
-- ============================================================
create policy "Allow authenticated reads"
  on storage.objects
  for select
  to authenticated
  using (bucket_id = 'submissions');

-- ============================================================
-- 5. Allow authenticated users to UPDATE (upsert) their files
-- ============================================================
create policy "Allow authenticated updates"
  on storage.objects
  for update
  to authenticated
  using (bucket_id = 'submissions');

-- ============================================================
-- 6. Allow the uploader to delete their own files
-- ============================================================
create policy "Owners can delete their files"
  on storage.objects
  for delete
  to authenticated
  using (
    bucket_id = 'submissions'
    and owner = auth.uid()
  );
