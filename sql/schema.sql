-- PerfX Supabase schema
create extension if not exists "pgcrypto";

create table if not exists profiles (
  id uuid primary key references auth.users(id) on delete cascade,
  email text unique not null,
  role text not null check (role in ('crm','influencer','manager','admin','owner')),
  full_name text,
  city text,
  phone text,
  onboarded boolean not null default false,
  status text not null default 'active' check (status in ('active','suspended')),
  last_active timestamptz default now()
);

create table if not exists projects (
  id uuid primary key default gen_random_uuid(),
  name text not null,
  brand text not null,
  budget numeric(14,2) not null default 0,
  deadline date,
  description text,
  crm_commission_pct numeric(5,2) not null default 15,
  influencer_rate_per_post numeric(12,2) not null default 0,
  platform_cut_pct numeric(5,2) not null default 10,
  status text not null default 'active' check (status in ('active','paused','completed')),
  logo_url text,
  created_at timestamptz not null default now()
);

create table if not exists crm_projects (
  id uuid primary key default gen_random_uuid(),
  crm_id uuid not null references profiles(id) on delete cascade,
  project_id uuid not null references projects(id) on delete cascade,
  referral_code text unique not null,
  created_at timestamptz default now(),
  unique(crm_id, project_id)
);

create table if not exists influencers (
  id uuid primary key default gen_random_uuid(),
  ig_user_id text unique not null,
  ig_username text not null,
  ig_token text,
  full_name text,
  email text,
  phone text,
  city text,
  niche text,
  follower_count int default 0,
  media_count int default 0,
  bank_name text,
  account_number text,
  ifsc_code text,
  pan_number text,
  onboarded boolean not null default false,
  created_at timestamptz default now()
);

create table if not exists influencer_projects (
  id uuid primary key default gen_random_uuid(),
  influencer_id uuid not null references influencers(id) on delete cascade,
  project_id uuid not null references projects(id) on delete cascade,
  crm_id uuid not null references profiles(id) on delete cascade,
  referral_code text not null,
  status text not null default 'pending' check (status in ('pending','approved','rejected')),
  applied_at timestamptz default now(),
  reviewed_at timestamptz,
  unique(influencer_id, project_id)
);

create table if not exists ig_metrics (
  id uuid primary key default gen_random_uuid(),
  influencer_id uuid not null references influencers(id) on delete cascade,
  followers int default 0,
  following int default 0,
  media_count int default 0,
  avg_likes numeric(12,2) default 0,
  avg_comments numeric(12,2) default 0,
  engagement_rate numeric(8,4) default 0,
  fetched_at timestamptz default now()
);

create table if not exists post_sheets (
  id uuid primary key default gen_random_uuid(),
  project_id uuid not null references projects(id),
  uploaded_by uuid references profiles(id),
  file_name text not null,
  status text not null default 'draft' check (status in ('draft','approved')),
  total_posts int not null default 0,
  total_amount numeric(14,2) not null default 0,
  notes text,
  uploaded_at timestamptz not null default now()
);

create table if not exists posts (
  id uuid primary key default gen_random_uuid(),
  post_sheet_id uuid not null references post_sheets(id) on delete cascade,
  project_id uuid not null references projects(id),
  influencer_id uuid references influencers(id),
  ig_username text not null,
  post_url text,
  post_date date,
  content_type text,
  likes int default 0,
  comments int default 0,
  views int default 0,
  rate_per_post numeric(12,2) default 0,
  influencer_amount numeric(12,2) default 0,
  crm_amount numeric(12,2) default 0,
  status text not null default 'pending'
);

create table if not exists payouts (
  id uuid primary key default gen_random_uuid(),
  post_sheet_id uuid not null references post_sheets(id) on delete cascade,
  project_id uuid not null references projects(id),
  influencer_id uuid not null references influencers(id),
  crm_id uuid references profiles(id),
  total_posts int not null default 0,
  gross_amount numeric(14,2) not null default 0,
  influencer_amount numeric(14,2) not null default 0,
  crm_amount numeric(14,2) not null default 0,
  platform_amount numeric(14,2) not null default 0,
  status text not null default 'pending' check (status in ('pending','paid')),
  paid_at timestamptz,
  payment_ref text,
  created_at timestamptz default now()
);

create table if not exists notifications (
  id uuid primary key default gen_random_uuid(),
  user_ig_id text,
  user_profile_id uuid references profiles(id),
  type text not null,
  title text not null,
  message text not null,
  read boolean not null default false,
  metadata jsonb not null default '{}'::jsonb,
  created_at timestamptz default now()
);

create table if not exists audit_logs (
  id uuid primary key default gen_random_uuid(),
  actor_id uuid references profiles(id),
  actor_email text,
  action text not null,
  entity_type text not null,
  entity_id text,
  metadata jsonb not null default '{}'::jsonb,
  created_at timestamptz not null default now()
);

create table if not exists platform_settings (
  key text primary key,
  value jsonb not null,
  updated_at timestamptz default now()
);

create table if not exists invite_tokens (
  id uuid primary key default gen_random_uuid(),
  token text unique not null,
  role text not null,
  email text,
  project_id uuid references projects(id),
  created_by uuid references profiles(id),
  used_by uuid references profiles(id),
  expires_at timestamptz,
  created_at timestamptz default now()
);

create index if not exists idx_influencer_projects_status on influencer_projects(status);
create index if not exists idx_payouts_status on payouts(status);
create index if not exists idx_audit_logs_created_at on audit_logs(created_at desc);

create or replace function notify_influencer_status_change()
returns trigger as $$
begin
  if new.status is distinct from old.status then
    insert into notifications (user_ig_id, type, title, message, metadata)
    values (
      (select ig_user_id from influencers where id = new.influencer_id),
      'application_status',
      'Application status updated',
      'Your status is now: ' || new.status,
      jsonb_build_object('project_id', new.project_id, 'status', new.status)
    );
  end if;
  return new;
end;
$$ language plpgsql;

drop trigger if exists trg_notify_influencer_status_change on influencer_projects;
create trigger trg_notify_influencer_status_change
after update on influencer_projects
for each row execute function notify_influencer_status_change();

alter table profiles enable row level security;
alter table projects enable row level security;
alter table influencer_projects enable row level security;

-- starter policies (tighten by role in production)
create policy if not exists "profiles self access" on profiles
for select using (auth.uid() = id);
