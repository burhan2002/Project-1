-- Run this in your Supabase SQL editor ONLY if you encounter permission issues when testing the remove feature.

-- Create a policy for classroom_members to allow classroom owners to delete students
CREATE POLICY "Classroom owners can remove students" 
ON classroom_members 
FOR DELETE 
USING (
  EXISTS (
    SELECT 1 FROM classrooms c 
    WHERE c.id = classroom_members.classroom_id 
      AND c.owneremail = auth.jwt()->>'email'
  )
);
