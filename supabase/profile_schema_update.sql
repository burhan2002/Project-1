-- 1. Add new columns to app_users table
alter table public.app_users 
  add column if not exists avatar_url text,
  add column if not exists bio text;

-- 2. Create profiles storage bucket if it doesn't exist
insert into storage.buckets (id, name, public)
values ('profiles', 'profiles', true)
on conflict (id) do nothing;

-- 3. Set up Storage RLS Policies
-- Allow anyone to read avatars (public bucket)
create policy "Public Access to Avatars"
on storage.objects for select
using ( bucket_id = 'profiles' );

-- Allow authenticated users to upload their own avatar
create policy "Users can upload their own avatar"
on storage.objects for insert
to authenticated
with check (
  bucket_id = 'profiles' AND
  (storage.foldername(name))[1] = auth.uid()::text
);

-- Allow users to update/delete their own avatar
create policy "Users can update their own avatar"
on storage.objects for update
to authenticated
using (
  bucket_id = 'profiles' AND
  (storage.foldername(name))[1] = auth.uid()::text
);

create policy "Users can delete their own avatar"
on storage.objects for delete
to authenticated
using (
  bucket_id = 'profiles' AND
  (storage.foldername(name))[1] = auth.uid()::text
);

-- 4. Update app_users RLS Policies (ensure users can update themselves)
drop policy if exists "app_users_auth_all" on public.app_users;

create policy "app_users_read_all"
on public.app_users for select
to authenticated
using ( true );

create policy "app_users_update_own"
on public.app_users for update
to authenticated
using ( auth.uid() = id )
with check ( auth.uid() = id );
