\set ON_ERROR_STOP on

begin;

insert into auth.users (id)
values
  ('60000000-0000-4000-8000-000000000001'),
  ('60000000-0000-4000-8000-000000000002'),
  ('60000000-0000-4000-8000-000000000003'),
  ('60000000-0000-4000-8000-000000000004');

insert into public.user_profile (id, alias, email, full_name, role, active)
values
  ('60000000-0000-4000-8000-000000000001', 'Priority user', 'priority-user@test.local', 'Priority User', 'user', true),
  ('60000000-0000-4000-8000-000000000002', 'Priority secondary', 'priority-secondary@test.local', 'Priority Secondary', 'secondary_admin', true),
  ('60000000-0000-4000-8000-000000000003', 'Priority main', 'priority-main@test.local', 'Priority Main', 'main_admin', true),
  ('60000000-0000-4000-8000-000000000004', 'Priority inactive', 'priority-inactive@test.local', 'Priority Inactive', 'main_admin', false);

insert into public.technician (
  id, name, alias, can_service_built_in, gas, commercial,
  can_service_stacked_washer, can_service_stacked_dryer
)
values
  ('61000000-0000-4000-8000-000000000001', 'Priority Test Technician', 'Priority Tech', false, false, false, false, false),
  ('61000000-0000-4000-8000-000000000002', 'Priority Other Technician', 'Other Priority Tech', false, false, false, false, false);

insert into public.unit (id, name, slug, display_order, active)
values
  ('62000000-0000-4000-8000-000000000001', 'Priority Test Unit', 'priority-test-unit', 10, true),
  ('62000000-0000-4000-8000-000000000002', 'Priority Archived Unit', 'priority-archived-unit', 20, true),
  ('62000000-0000-4000-8000-000000000003', 'Priority Spare Unit', 'priority-spare-unit', 30, true);

insert into public.brand_group (id, name, slug, active, display_order)
values
  ('63000000-0000-4000-8000-000000000001', 'Priority Test Group', 'priority-test-group', true, 10),
  ('63000000-0000-4000-8000-000000000002', 'Priority Archived Group', 'priority-archived-group', true, 20);

insert into public.brand (id, name, slug, group_id, active)
values
  ('64000000-0000-4000-8000-000000000001', 'Priority Test Brand', 'priority-test-brand', '63000000-0000-4000-8000-000000000001', true),
  ('64000000-0000-4000-8000-000000000002', 'Priority Archived Group Brand', 'priority-archived-group-brand', '63000000-0000-4000-8000-000000000002', true);

insert into public.specific_issue (id, name, slug, unit_id, active)
values
  ('65000000-0000-4000-8000-000000000001', 'Priority Test Issue', 'priority-test-issue', '62000000-0000-4000-8000-000000000001', true),
  ('65000000-0000-4000-8000-000000000002', 'Priority Archived Unit Issue', 'priority-archived-unit-issue', '62000000-0000-4000-8000-000000000002', true);

-- Run application queries as an authenticated main admin.
set local role authenticated;
select set_config(
  'request.jwt.claims',
  '{"sub":"60000000-0000-4000-8000-000000000003","role":"authenticated"}',
  true
);

-- Exactly one target per rule; different target kinds can coexist.
insert into public.technician_priority (id, technician_id, unit_id)
values ('66000000-0000-4000-8000-000000000001', '61000000-0000-4000-8000-000000000001', '62000000-0000-4000-8000-000000000001');
insert into public.technician_priority (id, technician_id, brand_id, priority_order)
values ('66000000-0000-4000-8000-000000000002', '61000000-0000-4000-8000-000000000001', '64000000-0000-4000-8000-000000000001', 2);
insert into public.technician_priority (id, technician_id, specific_issue_id, priority_order)
values ('66000000-0000-4000-8000-000000000003', '61000000-0000-4000-8000-000000000001', '65000000-0000-4000-8000-000000000001', 2);

do $$
begin
  if (select count(*) from public.technician_priority
      where technician_id = '61000000-0000-4000-8000-000000000001') <> 3
    or not exists (
      select 1 from public.technician_priority
      where id = '66000000-0000-4000-8000-000000000001' and priority_order = 1
    ) then
    raise exception 'three target kinds or default priority order failed';
  end if;

  begin
    insert into public.technician_priority (technician_id)
    values ('61000000-0000-4000-8000-000000000001');
    raise exception 'targetless rule was accepted';
  exception when check_violation then null;
  end;

  begin
    insert into public.technician_priority (technician_id, unit_id, brand_id)
    values ('61000000-0000-4000-8000-000000000001', '62000000-0000-4000-8000-000000000001', '64000000-0000-4000-8000-000000000001');
    raise exception 'rule with two targets was accepted';
  exception when check_violation then null;
  end;

  begin
    insert into public.technician_priority (technician_id, unit_id, priority_order)
    values ('61000000-0000-4000-8000-000000000001', '62000000-0000-4000-8000-000000000001', 0);
    raise exception 'zero priority order was accepted';
  exception when check_violation then null;
  end;

  begin
    insert into public.technician_priority (technician_id, unit_id)
    values ('61000000-0000-4000-8000-000000000001', '62000000-0000-4000-8000-000000000001');
    raise exception 'duplicate unit rule was accepted';
  exception when unique_violation then null;
  end;

  begin
    insert into public.technician_priority (technician_id, brand_id)
    values ('61000000-0000-4000-8000-000000000001', '64000000-0000-4000-8000-000000000001');
    raise exception 'duplicate brand rule was accepted';
  exception when unique_violation then null;
  end;

  begin
    insert into public.technician_priority (technician_id, specific_issue_id)
    values ('61000000-0000-4000-8000-000000000001', '65000000-0000-4000-8000-000000000001');
    raise exception 'duplicate issue rule was accepted';
  exception when unique_violation then null;
  end;

end;
$$;

-- Equal orders and the same target for different technicians are allowed.
insert into public.technician_priority (id, technician_id, unit_id)
values ('66000000-0000-4000-8000-000000000004', '61000000-0000-4000-8000-000000000002', '62000000-0000-4000-8000-000000000001');

update public.technician_priority set priority_order = 3
where id = '66000000-0000-4000-8000-000000000002';
do $$
begin
  if not exists (
    select 1 from public.technician_priority
    where id = '66000000-0000-4000-8000-000000000002' and priority_order = 3
  ) then
    raise exception 'main admin could not update priority order';
  end if;
end;
$$;

-- Archive parent records directly to test the priority policies in isolation.
set local role postgres;
do $$
begin
  -- As postgres, the FK can be checked without RLS rejecting the row first.
  begin
    insert into public.technician_priority (technician_id, unit_id)
    values ('61000000-0000-4000-8000-000000000001', '62000000-0000-4000-8000-000000000099');
    raise exception 'unknown unit was accepted';
  exception when foreign_key_violation then null;
  end;
end;
$$;
update public.unit set archived_at = statement_timestamp()
where id = '62000000-0000-4000-8000-000000000002';
update public.brand_group set archived_at = statement_timestamp()
where id = '63000000-0000-4000-8000-000000000002';

set local role authenticated;
do $$
begin
  begin
    insert into public.technician_priority (technician_id, unit_id)
    values ('61000000-0000-4000-8000-000000000001', '62000000-0000-4000-8000-000000000002');
    raise exception 'archived unit was accepted';
  exception when insufficient_privilege then null;
  end;

  begin
    insert into public.technician_priority (technician_id, brand_id)
    values ('61000000-0000-4000-8000-000000000001', '64000000-0000-4000-8000-000000000002');
    raise exception 'brand in archived group was accepted';
  exception when insufficient_privilege then null;
  end;

  begin
    insert into public.technician_priority (technician_id, specific_issue_id)
    values ('61000000-0000-4000-8000-000000000001', '65000000-0000-4000-8000-000000000002');
    raise exception 'issue under archived unit was accepted';
  exception when insufficient_privilege then null;
  end;

  begin
    update public.technician_priority
    set specific_issue_id = '65000000-0000-4000-8000-000000000002'
    where id = '66000000-0000-4000-8000-000000000003';
    raise exception 'rule changed to issue under archived unit';
  exception when insufficient_privilege then null;
  end;
end;
$$;

-- Secondary admins can read, but INSERT fails and UPDATE/DELETE affect zero rows.
select set_config(
  'request.jwt.claims',
  '{"sub":"60000000-0000-4000-8000-000000000002","role":"authenticated"}',
  true
);
do $$
declare
  affected integer;
begin
  if (select count(*) from public.technician_priority
      where technician_id = '61000000-0000-4000-8000-000000000001') <> 3 then
    raise exception 'secondary admin could not read active technician rules';
  end if;

  begin
    insert into public.technician_priority (technician_id, unit_id)
    values ('61000000-0000-4000-8000-000000000002', '62000000-0000-4000-8000-000000000003');
    raise exception 'secondary admin created a rule';
  exception when insufficient_privilege then null;
  end;

  update public.technician_priority set priority_order = 7
  where id = '66000000-0000-4000-8000-000000000001';
  get diagnostics affected = row_count;
  if affected <> 0 then
    raise exception 'secondary admin updated a rule';
  end if;

  delete from public.technician_priority
  where id = '66000000-0000-4000-8000-000000000001';
  get diagnostics affected = row_count;
  if affected <> 0 then
    raise exception 'secondary admin deleted a rule';
  end if;
end;
$$;

-- A deactivated account must not read data despite its stored main_admin role.
select set_config(
  'request.jwt.claims',
  '{"sub":"60000000-0000-4000-8000-000000000004","role":"authenticated"}',
  true
);
do $$
begin
  if exists (select 1 from public.technician_priority) then
    raise exception 'inactive account read priority rules';
  end if;
end;
$$;

set local role postgres;
update public.technician set archived_at = statement_timestamp()
where id = '61000000-0000-4000-8000-000000000001';

set local role authenticated;
select set_config(
  'request.jwt.claims',
  '{"sub":"60000000-0000-4000-8000-000000000001","role":"authenticated"}',
  true
);
do $$
begin
  if exists (
    select 1 from public.technician_priority
    where technician_id = '61000000-0000-4000-8000-000000000001'
  ) then
    raise exception 'user read archived technician rules';
  end if;
end;
$$;

select set_config(
  'request.jwt.claims',
  '{"sub":"60000000-0000-4000-8000-000000000003","role":"authenticated"}',
  true
);
do $$
declare
  affected integer;
begin
  if (select count(*) from public.technician_priority
      where technician_id = '61000000-0000-4000-8000-000000000001') <> 3 then
    raise exception 'main admin could not read archived technician rules';
  end if;

  update public.technician_priority set priority_order = 5
  where id = '66000000-0000-4000-8000-000000000001';
  get diagnostics affected = row_count;
  if affected <> 0 then
    raise exception 'main admin updated archived technician rule';
  end if;

  begin
    insert into public.technician_priority (technician_id, unit_id)
    values ('61000000-0000-4000-8000-000000000001', '62000000-0000-4000-8000-000000000003');
    raise exception 'rule created for archived technician';
  exception when insufficient_privilege then null;
  end;
end;
$$;

delete from public.technician_priority
where id = '66000000-0000-4000-8000-000000000001';
do $$
begin
  if exists (
    select 1 from public.technician_priority
    where id = '66000000-0000-4000-8000-000000000001'
  ) then
    raise exception 'main admin could not delete archived technician rule';
  end if;
end;
$$;

-- A permanent parent deletion removes its dependent rule through the FK.
set local role postgres;
delete from public.specific_issue
where id = '65000000-0000-4000-8000-000000000001';
do $$
begin
  if exists (
    select 1 from public.technician_priority
    where id = '66000000-0000-4000-8000-000000000003'
  ) then
    raise exception 'issue deletion did not cascade to priority rule';
  end if;
end;
$$;

rollback;

select 'technician priority integration tests passed' as result;
