--- 1. Create table: technician id, unit id, brand id and specific issue id are referencing other table values. 
--- Add constraint that allowes only one of the priority fields to be not null, according to the bussines rule. Add check for priority order to be > 0.
create table public.technician_priority (
    id uuid primary key default gen_random_uuid(),
    technician_id uuid references public.technician(id) on delete cascade NOT NULL,
    unit_id uuid references public.unit(id) on delete cascade,
    brand_id uuid references public.brand(id) on delete cascade,
    specific_issue_id uuid references public.specific_issue(id) on delete cascade,
    priority_order integer default 1 not null,
    constraint chk_one_priority_field_is_valid check(num_nonnulls(unit_id, brand_id, specific_issue_id) = 1),
    check (priority_order > 0)
);

--- 2. Create unique indexing for technician id - priority field pairs to avoid duplicate records.
--- Duplicate priority order for different technicians is allowed.
create unique index idx_unique_tech_priority_unit
on public.technician_priority (technician_id, unit_id)
where unit_id is not null;

create unique index idx_unique_tech_priority_brand
on public.technician_priority (technician_id, brand_id)
where brand_id is not null;

create unique index idx_unique_tech_priority_specific_issue
on public.technician_priority (technician_id, specific_issue_id)
where specific_issue_id is not null;

--- 3. Add RLS to the table
alter table public.technician_priority enable row level security;

grant select, insert, update, delete on public.technician_priority to authenticated;

-- Authenticated users can read the table, main admins and higher can also read priorities for archived technicians
create policy "Active users can read technician priorities"
  on public.technician_priority 
  for select 
  to authenticated
  using (
    public.current_app_role() is not null
    and (
      public.current_user_has_role('main_admin'::public.app_role)
      or exists(
        select 1
        from public.technician t
        where t.id = technician_priority.technician_id
        and t.archived_at is null
    ))
  );

-- Main admins can insert records if the referenced technician is not archived: check if the technician is not archived and referenced priority field is not archived before inserting
create policy "Main admins can create technician priorities"
on public.technician_priority
for insert
to authenticated
with check (
    public.current_user_has_role('main_admin'::public.app_role)
    and exists(
        select 1
        from public.technician t
        where t.id = public.technician_priority.technician_id
        and t.archived_at is null
    )
    and (
      public.technician_priority.unit_id is null 
      or exists(
        select 1 
        from public.unit u
        where u.id = public.technician_priority.unit_id
        and u.archived_at is null
    ))
    and (
      public.technician_priority.brand_id is null
      or exists(
        select 1
        from public.brand b
        where b.id = public.technician_priority.brand_id
          and b.archived_at is null 
          and exists(
            select 1
            from public.brand_group bg
            where bg.id = b.group_id
            and bg.archived_at is null
            )
        )
      )
    and (
      public.technician_priority.specific_issue_id is null
      or exists(
        select 1 
        from public.specific_issue s
        where s.id = public.technician_priority.specific_issue_id
        and s.archived_at is null
        and exists(
          select 1
          from public.unit u
          where u.id = s.unit_id
          and u.archived_at is null
        )
      )
    )
);

-- Main admins can update records if the referenced technician is not archived and new priority field reference value is not archived
create policy "Main admins can update technician priorities"
on public.technician_priority
for update
to authenticated
using(
    public.current_user_has_role('main_admin'::public.app_role)
    and exists(
        select 1
        from public.technician t
        where t.id = public.technician_priority.technician_id
        and t.archived_at is null
    ))
with check (
      public.current_user_has_role('main_admin'::public.app_role)
      and exists(
        select 1
        from public.technician t
        where t.id = public.technician_priority.technician_id
        and t.archived_at is null
      )
      and (
      public.technician_priority.unit_id is null 
      or exists(
        select 1 
        from public.unit u
        where u.id = public.technician_priority.unit_id
        and u.archived_at is null
    ))
      and (
      public.technician_priority.brand_id is null
      or exists(
        select 1
        from public.brand b
        where b.id = public.technician_priority.brand_id
          and b.archived_at is null 
          and exists(
            select 1
            from public.brand_group bg
            where bg.id = b.group_id
            and bg.archived_at is null
            )
        )
      )
      and (
        public.technician_priority.specific_issue_id is null
        or exists(
          select 1 
          from public.specific_issue s
          where s.id = public.technician_priority.specific_issue_id
          and s.archived_at is null
          and exists(
            select 1
            from public.unit u
            where u.id = s.unit_id
            and u.archived_at is null
          )
        )
      )
    );

-- Main admins can purge priority records
create policy "Main admins can purge technician priorities"
on public.technician_priority
for delete
to authenticated
using(
    public.current_user_has_role('main_admin'::public.app_role)
    and exists(
      select 1
      from public.technician t
      where t.id = public.technician_priority.technician_id
    )
);


