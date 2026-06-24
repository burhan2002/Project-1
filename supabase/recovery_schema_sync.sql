-- Recovery script for schema drift after manual table deletions.
-- Safe to run multiple times.

create extension if not exists pgcrypto;

create table if not exists public.app_users (
  id uuid primary key,
  email text not null unique,
  name text,
  full_name text,
  student_id text,
  role text,
  created_at timestamptz not null default now()
);

create table if not exists public.classrooms (
  id uuid primary key default gen_random_uuid(),
  name text not null,
  owneremail text not null,
  classcode text not null unique,
  description text not null default '',
  section text not null default '',
  students jsonb not null default '[]'::jsonb,
  createdat timestamptz not null default now()
);

create table if not exists public.classroom_members (
  user_id uuid not null,
  classroom_id uuid not null references public.classrooms(id) on delete cascade,
  studentemail text,
  student_id text,
  role text not null default 'student' check (role in ('student', 'teacher')),
  joined_at timestamptz not null default now(),
  primary key (user_id, classroom_id)
);

alter table public.classroom_members
  add column if not exists studentemail text,
  add column if not exists student_id text,
  add column if not exists joined_at timestamptz not null default now();

create table if not exists public.homeworks (
  id uuid primary key default gen_random_uuid(),
  classid uuid not null references public.classrooms(id) on delete cascade,
  title text not null,
  description text not null default '',
  assignedby text not null,
  instructions jsonb default '{}'::jsonb,
  attachments jsonb default '{}'::jsonb,
  deadline timestamptz,
  createdat timestamptz not null default now()
);

create table if not exists public.submissions (
  id uuid primary key default gen_random_uuid(),
  homeworkid uuid not null references public.homeworks(id) on delete cascade,
  userid uuid,
  studentemail text not null,
  code text,
  document text,
  submittedat timestamptz not null default now()
);

alter table public.submissions
  add column if not exists id uuid default gen_random_uuid(),
  add column if not exists userid uuid,
  add column if not exists studentemail text,
  add column if not exists code text,
  add column if not exists document text,
  add column if not exists submittedat timestamptz not null default now();

do $$
begin
  if not exists (
    select 1
    from pg_constraint
    where conname = 'submissions_pkey'
      and conrelid = 'public.submissions'::regclass
  ) then
    alter table public.submissions add primary key (id);
  end if;
exception
  when others then
    null;
end $$;

-- Normalize emails before dedupe/index creation.
update public.submissions
set studentemail = lower(trim(studentemail))
where studentemail is not null;

-- Keep the latest row for each (homeworkid, studentemail), delete older duplicates.
with ranked as (
  select
    ctid,
    row_number() over (
      partition by homeworkid, studentemail
      order by submittedat desc nulls last, ctid desc
    ) as rn
  from public.submissions
  where studentemail is not null
)
delete from public.submissions s
using ranked r
where s.ctid = r.ctid
  and r.rn > 1;

-- If userid exists, keep latest row for each (homeworkid, userid), delete older duplicates.
with ranked_user as (
  select
    ctid,
    row_number() over (
      partition by homeworkid, userid
      order by submittedat desc nulls last, ctid desc
    ) as rn
  from public.submissions
  where userid is not null
)
delete from public.submissions s
using ranked_user r
where s.ctid = r.ctid
  and r.rn > 1;

create unique index if not exists submissions_homeworkid_studentemail_key
  on public.submissions(homeworkid, studentemail);

create unique index if not exists submissions_homeworkid_userid_key
  on public.submissions(homeworkid, userid)
  where userid is not null;

create table if not exists public.materials (
  id uuid primary key default gen_random_uuid(),
  title text not null,
  description text not null default '',
  classid uuid not null references public.classrooms(id) on delete cascade,
  fileurl text,
  uploadedat timestamptz not null default now(),
  assignedby text
);

create table if not exists public.notices (
  id uuid primary key default gen_random_uuid(),
  classid uuid not null references public.classrooms(id) on delete cascade,
  content text not null,
  authoremail text not null,
  postedat timestamptz not null default now()
);

create table if not exists public.questions (
  id uuid primary key default gen_random_uuid(),
  classid uuid not null references public.classrooms(id) on delete cascade,
  authoremail text not null,
  question text not null,
  askedat timestamptz not null default now(),
  replies jsonb not null default '[]'::jsonb
);

create index if not exists classroom_members_classroom_id_idx on public.classroom_members(classroom_id);
create index if not exists classroom_members_studentemail_idx on public.classroom_members(studentemail);
create index if not exists homeworks_classid_idx on public.homeworks(classid);
create index if not exists submissions_homeworkid_idx on public.submissions(homeworkid);
create index if not exists submissions_studentemail_idx on public.submissions(studentemail);
create index if not exists materials_classid_idx on public.materials(classid);
create index if not exists notices_classid_idx on public.notices(classid);
create index if not exists questions_classid_idx on public.questions(classid);

alter table public.classrooms enable row level security;
alter table public.classroom_members enable row level security;
alter table public.homeworks enable row level security;
alter table public.submissions enable row level security;
alter table public.materials enable row level security;
alter table public.notices enable row level security;
alter table public.questions enable row level security;
alter table public.app_users enable row level security;

drop policy if exists "classrooms_auth_all" on public.classrooms;
create policy "classrooms_auth_all" on public.classrooms
  for all to authenticated
  using (true)
  with check (true);

drop policy if exists "classroom_members_auth_all" on public.classroom_members;
create policy "classroom_members_auth_all" on public.classroom_members
  for all to authenticated
  using (true)
  with check (true);

drop policy if exists "homeworks_auth_all" on public.homeworks;
create policy "homeworks_auth_all" on public.homeworks
  for all to authenticated
  using (true)
  with check (true);

drop policy if exists "submissions_auth_all" on public.submissions;
create policy "submissions_auth_all" on public.submissions
  for all to authenticated
  using (true)
  with check (true);

drop policy if exists "materials_auth_all" on public.materials;
create policy "materials_auth_all" on public.materials
  for all to authenticated
  using (true)
  with check (true);

drop policy if exists "notices_auth_all" on public.notices;
create policy "notices_auth_all" on public.notices
  for all to authenticated
  using (true)
  with check (true);

drop policy if exists "questions_auth_all" on public.questions;
create policy "questions_auth_all" on public.questions
  for all to authenticated
  using (true)
  with check (true);

drop policy if exists "app_users_auth_all" on public.app_users;
create policy "app_users_auth_all" on public.app_users
  for all to authenticated
  using (true)
  with check (true);
