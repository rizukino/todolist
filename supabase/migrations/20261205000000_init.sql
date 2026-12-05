-- Beres: skema awal. Setiap baris milik satu user; RLS memastikan user hanya melihat datanya sendiri.

create table public.lists (
  id          uuid primary key default gen_random_uuid(),
  owner_id    uuid not null default auth.uid() references auth.users (id) on delete cascade,
  name        text not null check (char_length(name) between 1 and 80),
  color       text not null default 'primary' check (color in ('primary', 'accent', 'tertiary', 'muted')),
  sort_order  int  not null default 0,
  is_inbox    boolean not null default false,
  archived_at timestamptz,
  updated_at  timestamptz not null default now()
);
create unique index lists_one_inbox_per_owner on public.lists (owner_id) where is_inbox;

create table public.tasks (
  id              uuid primary key default gen_random_uuid(),
  owner_id        uuid not null default auth.uid() references auth.users (id) on delete cascade,
  list_id         uuid not null references public.lists (id) on delete cascade,
  title           text not null check (char_length(title) between 1 and 500),
  notes           text not null default '',
  priority        smallint not null default 1 check (priority between 0 and 2),
  due_date        date,
  due_minutes     smallint check (due_minutes between 0 and 1439),
  reminders       text[] not null default '{}',
  recurrence_rule text,
  completed_at    timestamptz,
  sort_order      int not null default 0,
  updated_at      timestamptz not null default now(),
  deleted_at      timestamptz
);
create index tasks_owner_due on public.tasks (owner_id, due_date) where deleted_at is null;

create table public.subtasks (
  id         uuid primary key default gen_random_uuid(),
  task_id    uuid not null references public.tasks (id) on delete cascade,
  owner_id   uuid not null default auth.uid() references auth.users (id) on delete cascade,
  title      text not null check (char_length(title) between 1 and 300),
  is_done    boolean not null default false,
  sort_order int not null default 0,
  updated_at timestamptz not null default now()
);
create index subtasks_task on public.subtasks (task_id);

-- Dasar statistik dan gamifikasi nanti (spec P2).
create table public.task_events (
  id       bigint generated always as identity primary key,
  owner_id uuid not null default auth.uid() references auth.users (id) on delete cascade,
  task_id  uuid not null,
  type     text not null check (type in ('created', 'completed', 'updated')),
  at       timestamptz not null default now()
);

-- updated_at otomatis untuk sinkronisasi "perubahan terakhir menang".
create function public.touch_updated_at() returns trigger language plpgsql as $$
begin new.updated_at = now(); return new; end $$;
create trigger lists_touch    before update on public.lists    for each row execute function public.touch_updated_at();
create trigger tasks_touch    before update on public.tasks    for each row execute function public.touch_updated_at();
create trigger subtasks_touch before update on public.subtasks for each row execute function public.touch_updated_at();

-- Task tidak boleh ditaruh di list milik orang lain.
create function public.check_list_owner() returns trigger language plpgsql security invoker as $$
begin
  if not exists (select 1 from public.lists l where l.id = new.list_id and l.owner_id = new.owner_id) then
    raise exception 'list % bukan milik pemilik task', new.list_id;
  end if;
  return new;
end $$;
create trigger tasks_list_owner before insert or update of list_id, owner_id on public.tasks
  for each row execute function public.check_list_owner();

alter table public.lists       enable row level security;
alter table public.tasks       enable row level security;
alter table public.subtasks    enable row level security;
alter table public.task_events enable row level security;

create policy "milik sendiri" on public.lists for all to authenticated
  using ((select auth.uid()) = owner_id) with check ((select auth.uid()) = owner_id);
create policy "milik sendiri" on public.tasks for all to authenticated
  using ((select auth.uid()) = owner_id) with check ((select auth.uid()) = owner_id);
create policy "milik sendiri" on public.subtasks for all to authenticated
  using ((select auth.uid()) = owner_id)
  with check ((select auth.uid()) = owner_id
              and exists (select 1 from public.tasks t where t.id = task_id and t.owner_id = (select auth.uid())));
create policy "milik sendiri" on public.task_events for all to authenticated
  using ((select auth.uid()) = owner_id) with check ((select auth.uid()) = owner_id);
