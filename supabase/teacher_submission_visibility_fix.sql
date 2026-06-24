-- Apply this in Supabase SQL editor if teachers still cannot see student lists/submissions.

alter table public.classroom_members enable row level security;
alter table public.submissions enable row level security;

drop policy if exists "Allow members to view their classrooms" on public.classroom_members;
create policy "Allow members and owners to view classroom memberships"
  on public.classroom_members
  for select
  using (
    auth.uid() = user_id
    or exists (
      select 1
      from public.classrooms c
      where c.id = classroom_members.classroom_id
        and lower(c.owneremail) = lower(coalesce(auth.jwt() ->> 'email', ''))
    )
  );

drop policy if exists "Allow teachers to view class submissions" on public.submissions;
create policy "Allow teachers to view class submissions"
  on public.submissions
  for select
  using (
    exists (
      select 1
      from public.homeworks h
      join public.classrooms c on c.id = h.classid
      where h.id = submissions.homeworkid
        and lower(c.owneremail) = lower(coalesce(auth.jwt() ->> 'email', ''))
    )
  );

drop policy if exists "Allow students to manage their own submissions" on public.submissions;
create policy "Allow students to manage their own submissions"
  on public.submissions
  for all
  using (auth.uid() = userid)
  with check (auth.uid() = userid);
