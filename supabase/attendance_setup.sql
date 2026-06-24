
-- 1. Sessions table: one row per "class held on a date"
create table if not exists public.attendance_sessions (
  id           uuid primary key default gen_random_uuid(),
  classroom_id uuid not null references public.classrooms(id) on delete cascade,
  session_date date not null,
  created_by   uuid,
  created_at   timestamptz not null default now(),
  unique (classroom_id, session_date)
);

-- 2. Entries table: one row per student per session
create table if not exists public.attendance_entries (
  id              uuid primary key default gen_random_uuid(),
  session_id      uuid not null references public.attendance_sessions(id) on delete cascade,
  student_user_id uuid not null,
  present         boolean not null default false,
  marked_at       timestamptz not null default now(),
  unique (session_id, student_user_id)
);

-- 3. Indexes for fast queries
create index if not exists attendance_sessions_classroom_id_idx
  on public.attendance_sessions(classroom_id);

create index if not exists attendance_entries_session_id_idx
  on public.attendance_entries(session_id);

create index if not exists attendance_entries_student_idx
  on public.attendance_entries(student_user_id);

-- 4. Summary VIEW: per student per classroom
--    Shows total classes, total present, and percentage
create or replace view public.attendance_student_summary as
select
  cm.classroom_id,
  cm.user_id,
  cm.student_id,
  cm.studentemail                                       as email,
  count(distinct s.id)                                  as total_classes,
  count(distinct case when e.present = true then e.session_id end) as total_present,
  round(
    case
      when count(distinct s.id) = 0 then 0
      else count(distinct case when e.present = true then e.session_id end)::numeric
           * 100.0 / count(distinct s.id)
    end,
    2
  )                                                     as present_percent
from public.classroom_members cm
join public.attendance_sessions s
  on s.classroom_id = cm.classroom_id
left join public.attendance_entries e
  on e.session_id = s.id
 and e.student_user_id = cm.user_id
where cm.role = 'student'
group by cm.classroom_id, cm.user_id, cm.student_id, cm.studentemail;

-- 5. Enable RLS
alter table public.attendance_sessions enable row level security;
alter table public.attendance_entries  enable row level security;

-- 6. RLS Policies (authenticated users can read/write)
drop policy if exists "attendance_sessions_auth_all" on public.attendance_sessions;
create policy "attendance_sessions_auth_all" on public.attendance_sessions
  for all to authenticated
  using (true)
  with check (true);

drop policy if exists "attendance_entries_auth_all" on public.attendance_entries;
create policy "attendance_entries_auth_all" on public.attendance_entries
  for all to authenticated
  using (true)
  with check (true);

