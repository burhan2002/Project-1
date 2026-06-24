-- Fix for app_users RLS policies to allow profile saving (upsert)
-- Upsert requires both INSERT and UPDATE permissions.

-- 1. Ensure columns exist
ALTER TABLE public.app_users ADD COLUMN IF NOT EXISTS role text;
ALTER TABLE public.app_users ADD COLUMN IF NOT EXISTS avatar_url text;
ALTER TABLE public.app_users ADD COLUMN IF NOT EXISTS bio text;

-- 2. Ensure RLS is enabled
ALTER TABLE public.app_users ENABLE ROW LEVEL SECURITY;

-- 2. Drop existing restrictive policies if they exist to avoid conflicts
DROP POLICY IF EXISTS "app_users_read_all" ON public.app_users;
DROP POLICY IF EXISTS "app_users_update_own" ON public.app_users;
DROP POLICY IF EXISTS "app_users_auth_all" ON public.app_users;

-- 3. Create comprehensive policies
-- Allow all authenticated users to read any profile (needed for class lists etc.)
CREATE POLICY "app_users_read_all"
ON public.app_users FOR SELECT
TO authenticated
USING ( true );

-- Allow users to insert their own profile
CREATE POLICY "app_users_insert_own"
ON public.app_users FOR INSERT
TO authenticated
WITH CHECK ( auth.uid() = id );

-- Allow users to update their own profile
CREATE POLICY "app_users_update_own"
ON public.app_users FOR UPDATE
TO authenticated
USING ( auth.uid() = id )
WITH CHECK ( auth.uid() = id );
