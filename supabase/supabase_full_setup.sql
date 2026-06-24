-- ============================================================================
-- LEARNSPHERE SUPABASE FULL DATABASE SETUP SCRIPT
-- Contains: Tables, Indexes, Views, Functions, Storage & Secure RLS Policies
-- Safe to run multiple times (uses IF NOT EXISTS, CREATE OR REPLACE, and DROP IF EXISTS)
-- ============================================================================

-- Enable pgcrypto extension for gen_random_uuid()
create extension if not exists pgcrypto;

-- ============================================================================
-- 1. TABLE DEFINITIONS
-- ============================================================================

-- Profiles Table (app_users)
create table if not exists public.app_users (
  id uuid primary key,
  email text not null unique,
  name text,
  full_name text,
  student_id text,
  role text,
  avatar_url text,
  bio text,
  created_at timestamptz not null default now()
);

-- Classrooms Table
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

-- Classroom Members Junction Table
create table if not exists public.classroom_members (
  user_id uuid not null references public.app_users(id) on delete cascade,
  classroom_id uuid not null references public.classrooms(id) on delete cascade,
  studentemail text,
  student_id text,
  role text not null default 'student' check (role in ('student', 'teacher')),
  joined_at timestamptz not null default now(),
  primary key (user_id, classroom_id)
);

-- Homeworks Table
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

-- Submissions Table
create table if not exists public.submissions (
  id uuid primary key default gen_random_uuid(),
  homeworkid uuid not null references public.homeworks(id) on delete cascade,
  userid uuid references public.app_users(id) on delete cascade,
  studentemail text not null,
  code text,
  document text,
  submittedat timestamptz not null default now()
);

-- Materials Table
create table if not exists public.materials (
  id uuid primary key default gen_random_uuid(),
  title text not null,
  description text not null default '',
  classid uuid not null references public.classrooms(id) on delete cascade,
  fileurl text,
  uploadedat timestamptz not null default now(),
  assignedby text
);

-- Notices Table
create table if not exists public.notices (
  id uuid primary key default gen_random_uuid(),
  classid uuid not null references public.classrooms(id) on delete cascade,
  content text not null,
  authoremail text not null,
  postedat timestamptz not null default now()
);

-- Questions Table
create table if not exists public.questions (
  id uuid primary key default gen_random_uuid(),
  classid uuid not null references public.classrooms(id) on delete cascade,
  authoremail text not null,
  question text not null,
  askedat timestamptz not null default now(),
  replies jsonb not null default '[]'::jsonb
);

-- AI Chat Messages Table (for Gemini assistant history)
create table if not exists public.ai_chat_messages (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references public.app_users(id) on delete cascade,
  role text not null check (role in ('user', 'model')),
  content text not null,
  has_image boolean default false,
  created_at timestamptz default now()
);

-- Attendance Sessions Table
create table if not exists public.attendance_sessions (
  id           uuid primary key default gen_random_uuid(),
  classroom_id uuid not null references public.classrooms(id) on delete cascade,
  session_date date not null,
  created_by   uuid references public.app_users(id) on delete set null,
  created_at   timestamptz not null default now(),
  unique (classroom_id, session_date)
);

-- Attendance Entries Table
create table if not exists public.attendance_entries (
  id              uuid primary key default gen_random_uuid(),
  session_id      uuid not null references public.attendance_sessions(id) on delete cascade,
  student_user_id uuid not null references public.app_users(id) on delete cascade,
  present         boolean not null default false,
  marked_at       timestamptz not null default now(),
  unique (session_id, student_user_id)
);

-- Agora Live Sessions Table
create table if not exists public.live_sessions (
  id            uuid primary key default gen_random_uuid(),
  classroom_id  uuid not null references public.classrooms(id) on delete cascade,
  room_name     text not null,
  started_by    text not null,          -- teacher email
  is_active     boolean not null default true,
  started_at    timestamptz not null default now(),
  ended_at      timestamptz
);

-- App Notifications Table
create table if not exists public.app_notifications (
  id uuid primary key default gen_random_uuid(),
  recipient_user_id uuid not null references public.app_users(id) on delete cascade,
  classroom_id uuid references public.classrooms(id) on delete cascade,
  type text not null,                   -- 'assignment', 'live_session', 'quiz', etc.
  title text not null,
  body text not null,
  data jsonb default '{}'::jsonb,
  created_at timestamptz default now(),
  read_at timestamptz
);

-- Quiz Forms Table
create table if not exists public.quiz_forms (
  id uuid primary key default gen_random_uuid(),
  classroom_id uuid not null references public.classrooms(id) on delete cascade,
  title text not null,
  description text not null default '',
  is_published boolean not null default false,
  answers_published boolean not null default false,
  open_at timestamptz,
  close_at timestamptz,
  duration_minutes integer,
  show_score_after_submit boolean not null default true,
  marksheet_published boolean not null default false,
  created_by uuid references public.app_users(id) on delete set null,
  created_at timestamptz not null default now()
);

-- Quiz Questions Table
create table if not exists public.quiz_questions (
  id uuid primary key default gen_random_uuid(),
  quiz_id uuid not null references public.quiz_forms(id) on delete cascade,
  position integer not null,
  type text not null check (type in ('mcq', 'short')),
  prompt text not null,
  points integer not null default 1,
  model_answer text
);

-- Quiz Options Table
create table if not exists public.quiz_options (
  id uuid primary key default gen_random_uuid(),
  question_id uuid not null references public.quiz_questions(id) on delete cascade,
  position integer not null,
  label text not null,
  is_correct boolean not null default false
);

-- Quiz Attempts Table
create table if not exists public.quiz_attempts (
  id uuid primary key default gen_random_uuid(),
  quiz_id uuid not null references public.quiz_forms(id) on delete cascade,
  student_user_id uuid not null references public.app_users(id) on delete cascade,
  started_at timestamptz not null default now(),
  submitted_at timestamptz,
  score numeric,
  max_score numeric,
  unique (quiz_id, student_user_id)
);

-- Quiz Answers Table
create table if not exists public.quiz_answers (
  attempt_id uuid not null references public.quiz_attempts(id) on delete cascade,
  question_id uuid not null references public.quiz_questions(id) on delete cascade,
  selected_option_id uuid references public.quiz_options(id) on delete cascade,
  short_text text,
  primary key (attempt_id, question_id)
);


-- ============================================================================
-- 2. INDEXES
-- ============================================================================
create index if not exists classroom_members_classroom_id_idx on public.classroom_members(classroom_id);
create index if not exists classroom_members_user_id_idx on public.classroom_members(user_id);
create index if not exists classroom_members_studentemail_idx on public.classroom_members(studentemail);
create index if not exists homeworks_classid_idx on public.homeworks(classid);
create index if not exists submissions_homeworkid_idx on public.submissions(homeworkid);
create index if not exists submissions_studentemail_idx on public.submissions(studentemail);
create index if not exists submissions_userid_idx on public.submissions(userid);
create index if not exists materials_classid_idx on public.materials(classid);
create index if not exists notices_classid_idx on public.notices(classid);
create index if not exists questions_classid_idx on public.questions(classid);
create index if not exists ai_chat_messages_user_idx on public.ai_chat_messages(user_id, created_at);
create index if not exists attendance_sessions_classroom_id_idx on public.attendance_sessions(classroom_id);
create index if not exists attendance_entries_session_id_idx on public.attendance_entries(session_id);
create index if not exists attendance_entries_student_idx on public.attendance_entries(student_user_id);
create index if not exists idx_live_sessions_classroom_active on public.live_sessions (classroom_id, is_active);
create index if not exists app_notifications_recipient_idx on public.app_notifications(recipient_user_id);

-- Submissions unique constraints to prevent duplicate attempts
create unique index if not exists submissions_homeworkid_studentemail_key
  on public.submissions(homeworkid, studentemail);

create unique index if not exists submissions_homeworkid_userid_key
  on public.submissions(homeworkid, userid)
  where userid is not null;


-- ============================================================================
-- 3. VIEWS
-- ============================================================================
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


-- ============================================================================
-- 4. STORED PROCEDURES (Quiz Auto-Grading)
-- ============================================================================
create or replace function public.submit_quiz_attempt(p_attempt_id uuid)
returns public.quiz_attempts as $$
DECLARE
  v_quiz_id uuid;
  v_score numeric := 0;
  v_max_score numeric := 0;
  v_attempt public.quiz_attempts;
BEGIN
  -- Fetch quiz_id associated with this attempt
  select quiz_id into v_quiz_id
  from public.quiz_attempts
  where id = p_attempt_id;

  if v_quiz_id is null then
    raise exception 'Attempt not found';
  end if;

  -- Calculate max_score (sum of all question points)
  select coalesce(sum(points), 0) into v_max_score
  from public.quiz_questions
  where quiz_id = v_quiz_id;

  -- Calculate user score:
  -- MCQs: selected_option_id matches is_correct = true
  -- Short Answer: case-insensitive, trimmed comparison with model_answer
  select coalesce(sum(
    case 
      when q.type = 'mcq' then
        case 
          when a.selected_option_id is not null and exists (
            select 1 from public.quiz_options opt 
            where opt.id = a.selected_option_id 
              and opt.is_correct = true
          ) then q.points
          else 0
        end
      when q.type = 'short' then
        case 
          when q.model_answer is not null and lower(trim(a.short_text)) = lower(trim(q.model_answer)) then q.points
          else 0
        end
      else 0
    END
  ), 0) into v_score
  from public.quiz_questions q
  left join public.quiz_answers a on a.question_id = q.id and a.attempt_id = p_attempt_id
  where q.quiz_id = v_quiz_id;

  -- Update attempt records
  update public.quiz_attempts
  set 
    score = v_score,
    max_score = v_max_score,
    submitted_at = now()
  where id = p_attempt_id
  returning * into v_attempt;

  return v_attempt;
END;
$$ language plpgsql security definer;


-- ============================================================================
-- 5. STORAGE SETUP & SECURITY POLICIES
-- ============================================================================

-- Create storage buckets
insert into storage.buckets (id, name, public)
values ('profiles', 'profiles', true)
on conflict (id) do update set public = true;

insert into storage.buckets (id, name, public)
values ('submissions', 'submissions', true)
on conflict (id) do update set public = true;

-- Clean storage policies
drop policy if exists "Public Access to Avatars" on storage.objects;
drop policy if exists "Users can upload their own avatar" on storage.objects;
drop policy if exists "Users can update their own avatar" on storage.objects;
drop policy if exists "Users can delete their own avatar" on storage.objects;
drop policy if exists "Allow authenticated uploads" on storage.objects;
drop policy if exists "Allow authenticated reads" on storage.objects;
drop policy if exists "Allow authenticated updates" on storage.objects;
drop policy if exists "Owners can delete their files" on storage.objects;

-- 'profiles' bucket policies
create policy "Public Access to Avatars"
  on storage.objects for select
  using ( bucket_id = 'profiles' );

create policy "Users can upload their own avatar"
  on storage.objects for insert
  to authenticated
  with check (
    bucket_id = 'profiles' and
    (storage.foldername(name))[1] = auth.uid()::text
  );

create policy "Users can update their own avatar"
  on storage.objects for update
  to authenticated
  using (
    bucket_id = 'profiles' and
    (storage.foldername(name))[1] = auth.uid()::text
  );

create policy "Users can delete their own avatar"
  on storage.objects for delete
  to authenticated
  using (
    bucket_id = 'profiles' and
    (storage.foldername(name))[1] = auth.uid()::text
  );

-- 'submissions' bucket policies (classroom materials + student homeworks)
create policy "Allow authenticated uploads"
  on storage.objects for insert
  to authenticated
  with check ( bucket_id = 'submissions' );

create policy "Allow authenticated reads"
  on storage.objects for select
  to authenticated
  using ( bucket_id = 'submissions' );

create policy "Allow authenticated updates"
  on storage.objects for update
  to authenticated
  using ( bucket_id = 'submissions' );

create policy "Owners can delete their files"
  on storage.objects for delete
  to authenticated
  using (
    bucket_id = 'submissions'
    and owner = auth.uid()
  );


-- ============================================================================
-- 6. TABLE ROW LEVEL SECURITY (RLS) POLICIES
-- ============================================================================

-- Enable RLS on all tables
alter table public.app_users enable row level security;
alter table public.classrooms enable row level security;
alter table public.classroom_members enable row level security;
alter table public.homeworks enable row level security;
alter table public.submissions enable row level security;
alter table public.materials enable row level security;
alter table public.notices enable row level security;
alter table public.questions enable row level security;
alter table public.ai_chat_messages enable row level security;
alter table public.attendance_sessions enable row level security;
alter table public.attendance_entries enable row level security;
alter table public.live_sessions enable row level security;
alter table public.app_notifications enable row level security;
alter table public.quiz_forms enable row level security;
alter table public.quiz_questions enable row level security;
alter table public.quiz_options enable row level security;
alter table public.quiz_attempts enable row level security;
alter table public.quiz_answers enable row level security;


-- --- APP USERS POLICIES ---
drop policy if exists "app_users_read_all" on public.app_users;
drop policy if exists "app_users_insert_own" on public.app_users;
drop policy if exists "app_users_update_own" on public.app_users;
drop policy if exists "app_users_delete_own" on public.app_users;
drop policy if exists "app_users_auth_all" on public.app_users;

create policy "app_users_read_all" on public.app_users
  for select to authenticated using (true);

create policy "app_users_insert_own" on public.app_users
  for insert to authenticated with check (auth.uid() = id);

create policy "app_users_update_own" on public.app_users
  for update to authenticated using (auth.uid() = id) with check (auth.uid() = id);

create policy "app_users_delete_own" on public.app_users
  for delete to authenticated using (auth.uid() = id);


-- --- CLASSROOMS POLICIES ---
drop policy if exists "classrooms_select_all" on public.classrooms;
drop policy if exists "classrooms_insert_auth" on public.classrooms;
drop policy if exists "classrooms_update_owner" on public.classrooms;
drop policy if exists "classrooms_delete_owner" on public.classrooms;
drop policy if exists "classrooms_auth_all" on public.classrooms;

create policy "classrooms_select_all" on public.classrooms
  for select to authenticated using (true);

create policy "classrooms_insert_auth" on public.classrooms
  for insert to authenticated with check (true);

create policy "classrooms_update_owner" on public.classrooms
  for update to authenticated 
  using (lower(owneremail) = lower(coalesce(auth.jwt() ->> 'email', ''))) 
  with check (lower(owneremail) = lower(coalesce(auth.jwt() ->> 'email', '')));

create policy "classrooms_delete_owner" on public.classrooms
  for delete to authenticated 
  using (lower(owneremail) = lower(coalesce(auth.jwt() ->> 'email', '')));


-- --- CLASSROOM MEMBERS POLICIES ---
drop policy if exists "classroom_members_select" on public.classroom_members;
drop policy if exists "classroom_members_insert" on public.classroom_members;
drop policy if exists "classroom_members_update" on public.classroom_members;
drop policy if exists "classroom_members_delete" on public.classroom_members;
drop policy if exists "classroom_members_auth_all" on public.classroom_members;
drop policy if exists "Allow members and owners to view classroom memberships" on public.classroom_members;
drop policy if exists "Classroom owners can remove students" on public.classroom_members;

create policy "classroom_members_select" on public.classroom_members
  for select to authenticated using (
    auth.uid() = user_id or exists (
      select 1 from public.classrooms c 
      where c.id = classroom_id and lower(c.owneremail) = lower(coalesce(auth.jwt() ->> 'email', ''))
    )
  );

create policy "classroom_members_insert" on public.classroom_members
  for insert to authenticated with check (
    auth.uid() = user_id or exists (
      select 1 from public.classrooms c 
      where c.id = classroom_id and lower(c.owneremail) = lower(coalesce(auth.jwt() ->> 'email', ''))
    )
  );

create policy "classroom_members_update" on public.classroom_members
  for update to authenticated 
  using (
    auth.uid() = user_id or exists (
      select 1 from public.classrooms c 
      where c.id = classroom_id and lower(c.owneremail) = lower(coalesce(auth.jwt() ->> 'email', ''))
    )
  ) with check (
    auth.uid() = user_id or exists (
      select 1 from public.classrooms c 
      where c.id = classroom_id and lower(c.owneremail) = lower(coalesce(auth.jwt() ->> 'email', ''))
    )
  );

create policy "classroom_members_delete" on public.classroom_members
  for delete to authenticated using (
    auth.uid() = user_id or exists (
      select 1 from public.classrooms c 
      where c.id = classroom_id and lower(c.owneremail) = lower(coalesce(auth.jwt() ->> 'email', ''))
    )
  );


-- --- HOMEWORKS POLICIES ---
drop policy if exists "homeworks_select_members" on public.homeworks;
drop policy if exists "homeworks_insert_owner" on public.homeworks;
drop policy if exists "homeworks_update_owner" on public.homeworks;
drop policy if exists "homeworks_delete_owner" on public.homeworks;
drop policy if exists "homeworks_auth_all" on public.homeworks;
drop policy if exists "Allow all authenticated users to read homeworks" on public.homeworks;
drop policy if exists "Allow all authenticated users to insert homeworks" on public.homeworks;
drop policy if exists "Allow all authenticated users to update homeworks" on public.homeworks;
drop policy if exists "Allow all authenticated users to delete homeworks" on public.homeworks;

create policy "homeworks_select_members" on public.homeworks
  for select to authenticated using (
    exists (
      select 1 from public.classroom_members m 
      where m.classroom_id = classid and m.user_id = auth.uid()
    )
  );

create policy "homeworks_insert_owner" on public.homeworks
  for insert to authenticated with check (
    exists (
      select 1 from public.classrooms c 
      where c.id = classid and lower(c.owneremail) = lower(coalesce(auth.jwt() ->> 'email', ''))
    )
  );

create policy "homeworks_update_owner" on public.homeworks
  for update to authenticated 
  using (
    exists (
      select 1 from public.classrooms c 
      where c.id = classid and lower(c.owneremail) = lower(coalesce(auth.jwt() ->> 'email', ''))
    )
  ) with check (
    exists (
      select 1 from public.classrooms c 
      where c.id = classid and lower(c.owneremail) = lower(coalesce(auth.jwt() ->> 'email', ''))
    )
  );

create policy "homeworks_delete_owner" on public.homeworks
  for delete to authenticated using (
    exists (
      select 1 from public.classrooms c 
      where c.id = classid and lower(c.owneremail) = lower(coalesce(auth.jwt() ->> 'email', ''))
    )
  );


-- --- SUBMISSIONS POLICIES ---
drop policy if exists "submissions_select_policy" on public.submissions;
drop policy if exists "submissions_insert_policy" on public.submissions;
drop policy if exists "submissions_update_policy" on public.submissions;
drop policy if exists "submissions_delete_policy" on public.submissions;
drop policy if exists "submissions_auth_all" on public.submissions;
drop policy if exists "Allow teachers to view class submissions" on public.submissions;
drop policy if exists "Allow students to manage their own submissions" on public.submissions;

create policy "submissions_select_policy" on public.submissions
  for select to authenticated using (
    auth.uid() = userid or exists (
      select 1 from public.homeworks h
      join public.classrooms c on c.id = h.classid
      where h.id = homeworkid and lower(c.owneremail) = lower(coalesce(auth.jwt() ->> 'email', ''))
    )
  );

create policy "submissions_insert_policy" on public.submissions
  for insert to authenticated with check (
    auth.uid() = userid
  );

create policy "submissions_update_policy" on public.submissions
  for update to authenticated using (
    auth.uid() = userid
  ) with check (
    auth.uid() = userid
  );

create policy "submissions_delete_policy" on public.submissions
  for delete to authenticated using (
    auth.uid() = userid
  );


-- --- MATERIALS POLICIES ---
drop policy if exists "materials_select_members" on public.materials;
drop policy if exists "materials_insert_owner" on public.materials;
drop policy if exists "materials_update_owner" on public.materials;
drop policy if exists "materials_delete_owner" on public.materials;
drop policy if exists "materials_auth_all" on public.materials;
drop policy if exists "Allow all authenticated users to read materials" on public.materials;
drop policy if exists "Allow all authenticated users to insert materials" on public.materials;
drop policy if exists "Allow all authenticated users to update materials" on public.materials;
drop policy if exists "Allow all authenticated users to delete materials" on public.materials;

create policy "materials_select_members" on public.materials
  for select to authenticated using (
    exists (
      select 1 from public.classroom_members m 
      where m.classroom_id = classid and m.user_id = auth.uid()
    )
  );

create policy "materials_insert_owner" on public.materials
  for insert to authenticated with check (
    exists (
      select 1 from public.classrooms c 
      where c.id = classid and lower(c.owneremail) = lower(coalesce(auth.jwt() ->> 'email', ''))
    )
  );

create policy "materials_update_owner" on public.materials
  for update to authenticated 
  using (
    exists (
      select 1 from public.classrooms c 
      where c.id = classid and lower(c.owneremail) = lower(coalesce(auth.jwt() ->> 'email', ''))
    )
  ) with check (
    exists (
      select 1 from public.classrooms c 
      where c.id = classid and lower(c.owneremail) = lower(coalesce(auth.jwt() ->> 'email', ''))
    )
  );

create policy "materials_delete_owner" on public.materials
  for delete to authenticated using (
    exists (
      select 1 from public.classrooms c 
      where c.id = classid and lower(c.owneremail) = lower(coalesce(auth.jwt() ->> 'email', ''))
    )
  );


-- --- NOTICES POLICIES ---
drop policy if exists "notices_select_members" on public.notices;
drop policy if exists "notices_insert_owner" on public.notices;
drop policy if exists "notices_update_owner" on public.notices;
drop policy if exists "notices_delete_owner" on public.notices;
drop policy if exists "notices_auth_all" on public.notices;
drop policy if exists "Allow all authenticated users to read notices" on public.notices;
drop policy if exists "Allow all authenticated users to insert notices" on public.notices;
drop policy if exists "Allow all authenticated users to update notices" on public.notices;
drop policy if exists "Allow all authenticated users to delete notices" on public.notices;

create policy "notices_select_members" on public.notices
  for select to authenticated using (
    exists (
      select 1 from public.classroom_members m 
      where m.classroom_id = classid and m.user_id = auth.uid()
    )
  );

create policy "notices_insert_owner" on public.notices
  for insert to authenticated with check (
    exists (
      select 1 from public.classrooms c 
      where c.id = classid and lower(c.owneremail) = lower(coalesce(auth.jwt() ->> 'email', ''))
    )
  );

create policy "notices_update_owner" on public.notices
  for update to authenticated 
  using (
    exists (
      select 1 from public.classrooms c 
      where c.id = classid and lower(c.owneremail) = lower(coalesce(auth.jwt() ->> 'email', ''))
    )
  ) with check (
    exists (
      select 1 from public.classrooms c 
      where c.id = classid and lower(c.owneremail) = lower(coalesce(auth.jwt() ->> 'email', ''))
    )
  );

create policy "notices_delete_owner" on public.notices
  for delete to authenticated using (
    exists (
      select 1 from public.classrooms c 
      where c.id = classid and lower(c.owneremail) = lower(coalesce(auth.jwt() ->> 'email', ''))
    )
  );


-- --- QUESTIONS POLICIES ---
drop policy if exists "questions_select_members" on public.questions;
drop policy if exists "questions_insert_members" on public.questions;
drop policy if exists "questions_update_members" on public.questions;
drop policy if exists "questions_delete_policy" on public.questions;
drop policy if exists "questions_auth_all" on public.questions;

create policy "questions_select_members" on public.questions
  for select to authenticated using (
    exists (
      select 1 from public.classroom_members m 
      where m.classroom_id = classid and m.user_id = auth.uid()
    )
  );

create policy "questions_insert_members" on public.questions
  for insert to authenticated with check (
    exists (
      select 1 from public.classroom_members m 
      where m.classroom_id = classid and m.user_id = auth.uid()
    )
  );

-- Student/Teacher reply update capability (appends reply items inside the JSON array column)
create policy "questions_update_members" on public.questions
  for update to authenticated 
  using (
    exists (
      select 1 from public.classroom_members m 
      where m.classroom_id = classid and m.user_id = auth.uid()
    )
  ) with check (
    exists (
      select 1 from public.classroom_members m 
      where m.classroom_id = classid and m.user_id = auth.uid()
    )
  );

create policy "questions_delete_policy" on public.questions
  for delete to authenticated using (
    lower(authoremail) = lower(coalesce(auth.jwt() ->> 'email', '')) or exists (
      select 1 from public.classrooms c 
      where c.id = classid and lower(c.owneremail) = lower(coalesce(auth.jwt() ->> 'email', ''))
    )
  );


-- --- AI CHAT MESSAGES POLICIES ---
drop policy if exists "chat_messages_select" on public.ai_chat_messages;
drop policy if exists "chat_messages_insert" on public.ai_chat_messages;
drop policy if exists "chat_messages_delete" on public.ai_chat_messages;
drop policy if exists "chat_messages_update" on public.ai_chat_messages;

create policy "chat_messages_select" on public.ai_chat_messages
  for select to authenticated using (auth.uid() = user_id);

create policy "chat_messages_insert" on public.ai_chat_messages
  for insert to authenticated with check (auth.uid() = user_id);

create policy "chat_messages_update" on public.ai_chat_messages
  for update to authenticated using (auth.uid() = user_id) with check (auth.uid() = user_id);

create policy "chat_messages_delete" on public.ai_chat_messages
  for delete to authenticated using (auth.uid() = user_id);


-- --- ATTENDANCE SESSIONS POLICIES ---
drop policy if exists "attendance_sessions_select_members" on public.attendance_sessions;
drop policy if exists "attendance_sessions_insert_owner" on public.attendance_sessions;
drop policy if exists "attendance_sessions_update_owner" on public.attendance_sessions;
drop policy if exists "attendance_sessions_delete_owner" on public.attendance_sessions;
drop policy if exists "attendance_sessions_auth_all" on public.attendance_sessions;

create policy "attendance_sessions_select_members" on public.attendance_sessions
  for select to authenticated using (
    exists (
      select 1 from public.classroom_members m 
      where m.classroom_id = classroom_id and m.user_id = auth.uid()
    )
  );

create policy "attendance_sessions_insert_owner" on public.attendance_sessions
  for insert to authenticated with check (
    exists (
      select 1 from public.classrooms c 
      where c.id = classroom_id and lower(c.owneremail) = lower(coalesce(auth.jwt() ->> 'email', ''))
    )
  );

create policy "attendance_sessions_update_owner" on public.attendance_sessions
  for update to authenticated 
  using (
    exists (
      select 1 from public.classrooms c 
      where c.id = classroom_id and lower(c.owneremail) = lower(coalesce(auth.jwt() ->> 'email', ''))
    )
  ) with check (
    exists (
      select 1 from public.classrooms c 
      where c.id = classroom_id and lower(c.owneremail) = lower(coalesce(auth.jwt() ->> 'email', ''))
    )
  );

create policy "attendance_sessions_delete_owner" on public.attendance_sessions
  for delete to authenticated using (
    exists (
      select 1 from public.classrooms c 
      where c.id = classroom_id and lower(c.owneremail) = lower(coalesce(auth.jwt() ->> 'email', ''))
    )
  );


-- --- ATTENDANCE ENTRIES POLICIES ---
drop policy if exists "attendance_entries_select_policy" on public.attendance_entries;
drop policy if exists "attendance_entries_insert_policy" on public.attendance_entries;
drop policy if exists "attendance_entries_update_policy" on public.attendance_entries;
drop policy if exists "attendance_entries_delete_policy" on public.attendance_entries;
drop policy if exists "attendance_entries_auth_all" on public.attendance_entries;

create policy "attendance_entries_select_policy" on public.attendance_entries
  for select to authenticated using (
    auth.uid() = student_user_id or exists (
      select 1 from public.attendance_sessions s
      join public.classrooms c on c.id = s.classroom_id
      where s.id = session_id and lower(c.owneremail) = lower(coalesce(auth.jwt() ->> 'email', ''))
    )
  );

create policy "attendance_entries_insert_policy" on public.attendance_entries
  for insert to authenticated with check (
    exists (
      select 1 from public.attendance_sessions s
      join public.classrooms c on c.id = s.classroom_id
      where s.id = session_id and lower(c.owneremail) = lower(coalesce(auth.jwt() ->> 'email', ''))
    )
  );

create policy "attendance_entries_update_policy" on public.attendance_entries
  for update to authenticated 
  using (
    exists (
      select 1 from public.attendance_sessions s
      join public.classrooms c on c.id = s.classroom_id
      where s.id = session_id and lower(c.owneremail) = lower(coalesce(auth.jwt() ->> 'email', ''))
    )
  ) with check (
    exists (
      select 1 from public.attendance_sessions s
      join public.classrooms c on c.id = s.classroom_id
      where s.id = session_id and lower(c.owneremail) = lower(coalesce(auth.jwt() ->> 'email', ''))
    )
  );

create policy "attendance_entries_delete_policy" on public.attendance_entries
  for delete to authenticated using (
    exists (
      select 1 from public.attendance_sessions s
      join public.classrooms c on c.id = s.classroom_id
      where s.id = session_id and lower(c.owneremail) = lower(coalesce(auth.jwt() ->> 'email', ''))
    )
  );


-- --- LIVE SESSIONS POLICIES ---
drop policy if exists "live_sessions_select" on public.live_sessions;
drop policy if exists "live_sessions_insert" on public.live_sessions;
drop policy if exists "live_sessions_update" on public.live_sessions;
drop policy if exists "live_sessions_delete" on public.live_sessions;

create policy "live_sessions_select" on public.live_sessions
  for select to authenticated using (
    exists (
      select 1 from public.classroom_members m 
      where m.classroom_id = classroom_id and m.user_id = auth.uid()
    )
  );

create policy "live_sessions_insert" on public.live_sessions
  for insert to authenticated with check (
    exists (
      select 1 from public.classrooms c 
      where c.id = classroom_id and lower(c.owneremail) = lower(coalesce(auth.jwt() ->> 'email', ''))
    )
  );

create policy "live_sessions_update" on public.live_sessions
  for update to authenticated 
  using (
    exists (
      select 1 from public.classrooms c 
      where c.id = classroom_id and lower(c.owneremail) = lower(coalesce(auth.jwt() ->> 'email', ''))
    )
  ) with check (
    exists (
      select 1 from public.classrooms c 
      where c.id = classroom_id and lower(c.owneremail) = lower(coalesce(auth.jwt() ->> 'email', ''))
    )
  );

create policy "live_sessions_delete" on public.live_sessions
  for delete to authenticated using (
    exists (
      select 1 from public.classrooms c 
      where c.id = classroom_id and lower(c.owneremail) = lower(coalesce(auth.jwt() ->> 'email', ''))
    )
  );


-- --- APP NOTIFICATIONS POLICIES ---
drop policy if exists "notifications_select" on public.app_notifications;
drop policy if exists "notifications_insert" on public.app_notifications;
drop policy if exists "notifications_update" on public.app_notifications;
drop policy if exists "notifications_delete" on public.app_notifications;

create policy "notifications_select" on public.app_notifications
  for select to authenticated using (auth.uid() = recipient_user_id);

create policy "notifications_insert" on public.app_notifications
  for insert to authenticated with check (true);

create policy "notifications_update" on public.app_notifications
  for update to authenticated using (auth.uid() = recipient_user_id) with check (auth.uid() = recipient_user_id);

create policy "notifications_delete" on public.app_notifications
  for delete to authenticated using (auth.uid() = recipient_user_id);


-- --- QUIZ FORMS POLICIES ---
drop policy if exists "quiz_forms_select_policy" on public.quiz_forms;
drop policy if exists "quiz_forms_insert_policy" on public.quiz_forms;
drop policy if exists "quiz_forms_update_policy" on public.quiz_forms;
drop policy if exists "quiz_forms_delete_policy" on public.quiz_forms;

create policy "quiz_forms_select_policy" on public.quiz_forms
  for select to authenticated using (
    exists (
      select 1 from public.classrooms c 
      where c.id = classroom_id 
        and (
          lower(c.owneremail) = lower(coalesce(auth.jwt() ->> 'email', ''))
          or lower(c.owneremail) = lower(coalesce((select email from public.app_users where id = auth.uid()), ''))
        )
    )
    or exists (
      select 1 from public.classroom_members m
      where m.classroom_id = classroom_id and m.user_id = auth.uid() and m.role = 'teacher'
    )
    or (
      is_published = true and exists (
        select 1 from public.classroom_members m 
        where m.classroom_id = classroom_id and m.user_id = auth.uid()
      )
    )
  );

create policy "quiz_forms_insert_policy" on public.quiz_forms
  for insert to authenticated with check (
    exists (
      select 1 from public.classrooms c 
      where c.id = classroom_id 
        and (
          lower(c.owneremail) = lower(coalesce(auth.jwt() ->> 'email', ''))
          or lower(c.owneremail) = lower(coalesce((select email from public.app_users where id = auth.uid()), ''))
        )
    )
    or exists (
      select 1 from public.classroom_members m
      where m.classroom_id = classroom_id and m.user_id = auth.uid() and m.role = 'teacher'
    )
  );

create policy "quiz_forms_update_policy" on public.quiz_forms
  for update to authenticated 
  using (
    exists (
      select 1 from public.classrooms c 
      where c.id = classroom_id 
        and (
          lower(c.owneremail) = lower(coalesce(auth.jwt() ->> 'email', ''))
          or lower(c.owneremail) = lower(coalesce((select email from public.app_users where id = auth.uid()), ''))
        )
    )
    or exists (
      select 1 from public.classroom_members m
      where m.classroom_id = classroom_id and m.user_id = auth.uid() and m.role = 'teacher'
    )
  ) with check (
    exists (
      select 1 from public.classrooms c 
      where c.id = classroom_id 
        and (
          lower(c.owneremail) = lower(coalesce(auth.jwt() ->> 'email', ''))
          or lower(c.owneremail) = lower(coalesce((select email from public.app_users where id = auth.uid()), ''))
        )
    )
    or exists (
      select 1 from public.classroom_members m
      where m.classroom_id = classroom_id and m.user_id = auth.uid() and m.role = 'teacher'
    )
  );

create policy "quiz_forms_delete_policy" on public.quiz_forms
  for delete to authenticated using (
    exists (
      select 1 from public.classrooms c 
      where c.id = classroom_id 
        and (
          lower(c.owneremail) = lower(coalesce(auth.jwt() ->> 'email', ''))
          or lower(c.owneremail) = lower(coalesce((select email from public.app_users where id = auth.uid()), ''))
        )
    )
    or exists (
      select 1 from public.classroom_members m
      where m.classroom_id = classroom_id and m.user_id = auth.uid() and m.role = 'teacher'
    )
  );


-- --- QUIZ QUESTIONS POLICIES ---
drop policy if exists "quiz_questions_select_policy" on public.quiz_questions;
drop policy if exists "quiz_questions_insert_policy" on public.quiz_questions;
drop policy if exists "quiz_questions_update_policy" on public.quiz_questions;
drop policy if exists "quiz_questions_delete_policy" on public.quiz_questions;

create policy "quiz_questions_select_policy" on public.quiz_questions
  for select to authenticated using (
    exists (
      select 1 from public.quiz_forms f
      join public.classroom_members m on m.classroom_id = f.classroom_id
      where f.id = quiz_id and m.user_id = auth.uid()
    )
  );

create policy "quiz_questions_insert_policy" on public.quiz_questions
  for insert to authenticated with check (
    exists (
      select 1 from public.quiz_forms f
      join public.classrooms c on c.id = f.classroom_id
      where f.id = quiz_id 
        and (
          lower(c.owneremail) = lower(coalesce(auth.jwt() ->> 'email', ''))
          or lower(c.owneremail) = lower(coalesce((select email from public.app_users where id = auth.uid()), ''))
        )
    )
    or exists (
      select 1 from public.quiz_forms f
      join public.classroom_members m on m.classroom_id = f.classroom_id
      where f.id = quiz_id and m.user_id = auth.uid() and m.role = 'teacher'
    )
  );

create policy "quiz_questions_update_policy" on public.quiz_questions
  for update to authenticated 
  using (
    exists (
      select 1 from public.quiz_forms f
      join public.classrooms c on c.id = f.classroom_id
      where f.id = quiz_id 
        and (
          lower(c.owneremail) = lower(coalesce(auth.jwt() ->> 'email', ''))
          or lower(c.owneremail) = lower(coalesce((select email from public.app_users where id = auth.uid()), ''))
        )
    )
    or exists (
      select 1 from public.quiz_forms f
      join public.classroom_members m on m.classroom_id = f.classroom_id
      where f.id = quiz_id and m.user_id = auth.uid() and m.role = 'teacher'
    )
  ) with check (
    exists (
      select 1 from public.quiz_forms f
      join public.classrooms c on c.id = f.classroom_id
      where f.id = quiz_id 
        and (
          lower(c.owneremail) = lower(coalesce(auth.jwt() ->> 'email', ''))
          or lower(c.owneremail) = lower(coalesce((select email from public.app_users where id = auth.uid()), ''))
        )
    )
    or exists (
      select 1 from public.quiz_forms f
      join public.classroom_members m on m.classroom_id = f.classroom_id
      where f.id = quiz_id and m.user_id = auth.uid() and m.role = 'teacher'
    )
  );

create policy "quiz_questions_delete_policy" on public.quiz_questions
  for delete to authenticated using (
    exists (
      select 1 from public.quiz_forms f
      join public.classrooms c on c.id = f.classroom_id
      where f.id = quiz_id 
        and (
          lower(c.owneremail) = lower(coalesce(auth.jwt() ->> 'email', ''))
          or lower(c.owneremail) = lower(coalesce((select email from public.app_users where id = auth.uid()), ''))
        )
    )
    or exists (
      select 1 from public.quiz_forms f
      join public.classroom_members m on m.classroom_id = f.classroom_id
      where f.id = quiz_id and m.user_id = auth.uid() and m.role = 'teacher'
    )
  );


-- --- QUIZ OPTIONS POLICIES ---
drop policy if exists "quiz_options_select_policy" on public.quiz_options;
drop policy if exists "quiz_options_insert_policy" on public.quiz_options;
drop policy if exists "quiz_options_update_policy" on public.quiz_options;
drop policy if exists "quiz_options_delete_policy" on public.quiz_options;

create policy "quiz_options_select_policy" on public.quiz_options
  for select to authenticated using (
    exists (
      select 1 from public.quiz_questions q
      join public.quiz_forms f on f.id = q.quiz_id
      join public.classroom_members m on m.classroom_id = f.classroom_id
      where q.id = question_id and m.user_id = auth.uid()
    )
  );

create policy "quiz_options_insert_policy" on public.quiz_options
  for insert to authenticated with check (
    exists (
      select 1 from public.quiz_questions q
      join public.quiz_forms f on f.id = q.quiz_id
      join public.classrooms c on c.id = f.classroom_id
      where q.id = question_id 
        and (
          lower(c.owneremail) = lower(coalesce(auth.jwt() ->> 'email', ''))
          or lower(c.owneremail) = lower(coalesce((select email from public.app_users where id = auth.uid()), ''))
        )
    )
    or exists (
      select 1 from public.quiz_questions q
      join public.quiz_forms f on f.id = q.quiz_id
      join public.classroom_members m on m.classroom_id = f.classroom_id
      where q.id = question_id and m.user_id = auth.uid() and m.role = 'teacher'
    )
  );

create policy "quiz_options_update_policy" on public.quiz_options
  for update to authenticated 
  using (
    exists (
      select 1 from public.quiz_questions q
      join public.quiz_forms f on f.id = q.quiz_id
      join public.classrooms c on c.id = f.classroom_id
      where q.id = question_id 
        and (
          lower(c.owneremail) = lower(coalesce(auth.jwt() ->> 'email', ''))
          or lower(c.owneremail) = lower(coalesce((select email from public.app_users where id = auth.uid()), ''))
        )
    )
    or exists (
      select 1 from public.quiz_questions q
      join public.quiz_forms f on f.id = q.quiz_id
      join public.classroom_members m on m.classroom_id = f.classroom_id
      where q.id = question_id and m.user_id = auth.uid() and m.role = 'teacher'
    )
  ) with check (
    exists (
      select 1 from public.quiz_questions q
      join public.quiz_forms f on f.id = q.quiz_id
      join public.classrooms c on c.id = f.classroom_id
      where q.id = question_id 
        and (
          lower(c.owneremail) = lower(coalesce(auth.jwt() ->> 'email', ''))
          or lower(c.owneremail) = lower(coalesce((select email from public.app_users where id = auth.uid()), ''))
        )
    )
    or exists (
      select 1 from public.quiz_questions q
      join public.quiz_forms f on f.id = q.quiz_id
      join public.classroom_members m on m.classroom_id = f.classroom_id
      where q.id = question_id and m.user_id = auth.uid() and m.role = 'teacher'
    )
  );

create policy "quiz_options_delete_policy" on public.quiz_options
  for delete to authenticated using (
    exists (
      select 1 from public.quiz_questions q
      join public.quiz_forms f on f.id = q.quiz_id
      join public.classrooms c on c.id = f.classroom_id
      where q.id = question_id 
        and (
          lower(c.owneremail) = lower(coalesce(auth.jwt() ->> 'email', ''))
          or lower(c.owneremail) = lower(coalesce((select email from public.app_users where id = auth.uid()), ''))
        )
    )
    or exists (
      select 1 from public.quiz_questions q
      join public.quiz_forms f on f.id = q.quiz_id
      join public.classroom_members m on m.classroom_id = f.classroom_id
      where q.id = question_id and m.user_id = auth.uid() and m.role = 'teacher'
    )
  );


-- --- QUIZ ATTEMPTS POLICIES ---
drop policy if exists "quiz_attempts_select_policy" on public.quiz_attempts;
drop policy if exists "quiz_attempts_insert_policy" on public.quiz_attempts;
drop policy if exists "quiz_attempts_update_policy" on public.quiz_attempts;
drop policy if exists "quiz_attempts_delete_policy" on public.quiz_attempts;

create policy "quiz_attempts_select_policy" on public.quiz_attempts
  for select to authenticated using (
    student_user_id = auth.uid() 
    or exists (
      select 1 from public.quiz_forms f
      join public.classrooms c on c.id = f.classroom_id
      where f.id = quiz_id 
        and (
          lower(c.owneremail) = lower(coalesce(auth.jwt() ->> 'email', ''))
          or lower(c.owneremail) = lower(coalesce((select email from public.app_users where id = auth.uid()), ''))
        )
    )
    or exists (
      select 1 from public.quiz_forms f
      join public.classroom_members m on m.classroom_id = f.classroom_id
      where f.id = quiz_id and m.user_id = auth.uid() and m.role = 'teacher'
    )
  );

create policy "quiz_attempts_insert_policy" on public.quiz_attempts
  for insert to authenticated with check (
    student_user_id = auth.uid()
  );

-- Update allows user to save status/details (auto-grading runs under security definer)
create policy "quiz_attempts_update_policy" on public.quiz_attempts
  for update to authenticated 
  using ( student_user_id = auth.uid() ) 
  with check ( student_user_id = auth.uid() );

create policy "quiz_attempts_delete_policy" on public.quiz_attempts
  for delete to authenticated using ( student_user_id = auth.uid() );


-- --- QUIZ ANSWERS POLICIES ---
drop policy if exists "quiz_answers_select_policy" on public.quiz_answers;
drop policy if exists "quiz_answers_insert_policy" on public.quiz_answers;
drop policy if exists "quiz_answers_update_policy" on public.quiz_answers;
drop policy if exists "quiz_answers_delete_policy" on public.quiz_answers;

create policy "quiz_answers_select_policy" on public.quiz_answers
  for select to authenticated using (
    exists (
      select 1 from public.quiz_attempts a
      where a.id = attempt_id and a.student_user_id = auth.uid()
    ) or exists (
      select 1 from public.quiz_attempts a
      join public.quiz_forms f on f.id = a.quiz_id
      join public.classrooms c on c.id = f.classroom_id
      where a.id = attempt_id and lower(c.owneremail) = lower(coalesce(auth.jwt() ->> 'email', ''))
    )
  );

create policy "quiz_answers_insert_policy" on public.quiz_answers
  for insert to authenticated with check (
    exists (
      select 1 from public.quiz_attempts a
      where a.id = attempt_id and a.student_user_id = auth.uid()
    )
  );

create policy "quiz_answers_update_policy" on public.quiz_answers
  for update to authenticated 
  using (
    exists (
      select 1 from public.quiz_attempts a
      where a.id = attempt_id and a.student_user_id = auth.uid()
    )
  ) with check (
    exists (
      select 1 from public.quiz_attempts a
      where a.id = attempt_id and a.student_user_id = auth.uid()
    )
  );

create policy "quiz_answers_delete_policy" on public.quiz_answers
  for delete to authenticated using (
    exists (
      select 1 from public.quiz_attempts a
      where a.id = attempt_id and a.student_user_id = auth.uid()
    )
  );


-- ============================================================================
-- 7. REALTIME REPLICATION CONFIGURATION
-- ============================================================================
do $$ 
begin
  if not exists (select 1 from pg_publication where pubname = 'supabase_realtime') then
    create publication supabase_realtime;
  end if;
exception
  when others then
    null;
end $$;

-- Proactively add tables to the replication list safely
do $$
begin
  alter publication supabase_realtime add table public.live_sessions;
exception when others then null;
end $$;

do $$
begin
  alter publication supabase_realtime add table public.app_notifications;
exception when others then null;
end $$;

do $$
begin
  alter publication supabase_realtime add table public.homeworks;
exception when others then null;
end $$;
