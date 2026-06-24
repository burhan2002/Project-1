-- classroom_members junction table with RLS
create table if not exists public.classroom_members (
  user_id uuid references app_users(id) not null,
  classroom_id uuid references classrooms(id) not null,
  role text not null check (role in ('student', 'teacher')),
  joined_at timestamptz not null default now(),
  primary key (user_id, classroom_id)
);

alter table public.classroom_members enable row level security;

create policy "Allow members to view their classrooms"
  on public.classroom_members
  for select
  using (auth.uid() = user_id);

create policy "Allow users to join classrooms"
  on public.classroom_members
  for insert
  with check (auth.uid() = user_id);

create policy "Allow users to leave classrooms"
  on public.classroom_members
  for delete
  using (auth.uid() = user_id);
