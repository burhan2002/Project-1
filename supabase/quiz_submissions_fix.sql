-- Add the marksheet_published column to quiz_forms table
ALTER TABLE public.quiz_forms
  ADD COLUMN IF NOT EXISTS marksheet_published boolean DEFAULT false;
