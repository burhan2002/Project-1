create extension if not exists pgcrypto;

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

create table if not exists public.enrollments (
  classroomid uuid not null references public.classrooms(id) on delete cascade,
  studentemail text not null,
  joinedat timestamptz not null default now(),
  primary key (classroomid, studentemail)
);

create index if not exists enrollments_studentemail_idx
  on public.enrollments (studentemail);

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
  homeworkid uuid not null references public.homeworks(id) on delete cascade,
  studentemail text not null,
  code text,
  document text,
  submittedat timestamptz not null default now(),
  primary key (homeworkid, studentemail)
);

insert into public.enrollments (classroomid, studentemail)
select c.id, lower(student.value::text)::text as studentemail
from public.classrooms c
cross join lateral jsonb_array_elements_text(
  case
    when jsonb_typeof(c.students) = 'array' then c.students
    else '[]'::jsonb
  end
) as student(value)
on conflict (classroomid, studentemail) do nothing;
