-- Fix for 'profiles' storage bucket and policies

-- 1. Create the 'profiles' bucket if it doesn't exist
INSERT INTO storage.buckets (id, name, public)
VALUES ('profiles', 'profiles', true)
ON CONFLICT (id) DO UPDATE SET public = true;

-- 2. Drop existing policies to avoid conflicts
DROP POLICY IF EXISTS "Public Access to Avatars" ON storage.objects;
DROP POLICY IF EXISTS "Users can upload their own avatar" ON storage.objects;
DROP POLICY IF EXISTS "Users can update their own avatar" ON storage.objects;
DROP POLICY IF EXISTS "Users can delete their own avatar" ON storage.objects;
DROP POLICY IF EXISTS "Allow authenticated uploads to profiles" ON storage.objects;
DROP POLICY IF EXISTS "Allow authenticated selects from profiles" ON storage.objects;

-- 3. Policy: Allow anyone to read profiles (publicly accessible avatars)
CREATE POLICY "Public Access to Avatars"
ON storage.objects FOR SELECT
USING ( bucket_id = 'profiles' );

-- 4. Policy: Allow authenticated users to upload to their own folder
CREATE POLICY "Allow authenticated uploads to profiles"
ON storage.objects FOR INSERT
TO authenticated
WITH CHECK (
  bucket_id = 'profiles' AND
  (storage.foldername(name))[1] = auth.uid()::text
);

-- 5. Policy: Allow authenticated users to update their own avatar
CREATE POLICY "Allow authenticated updates to profiles"
ON storage.objects FOR UPDATE
TO authenticated
USING (
  bucket_id = 'profiles' AND
  (storage.foldername(name))[1] = auth.uid()::text
);

-- 6. Policy: Allow authenticated users to delete their own avatar
CREATE POLICY "Allow authenticated deletes from profiles"
ON storage.objects FOR DELETE
TO authenticated
USING (
  bucket_id = 'profiles' AND
  (storage.foldername(name))[1] = auth.uid()::text
);
