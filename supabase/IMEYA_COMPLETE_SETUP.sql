-- IMEYA setup bundle: run this entire file once in Supabase SQL Editor.
-- Combines migration 001 and 002 in order.

-- IMEYA multi-tenant hospitality budgeting core. Apply in Supabase SQL Editor.
create extension if not exists pgcrypto;
create type public.imeya_role as enum ('SUPER_ADMIN','CORPORATE_FPA','SBU_GM','DEPARTMENT_HEAD','AUDITOR');
create type public.budget_version as enum ('ORIGINAL_BUDGET','LE_FORECAST','ACTUAL');
create type public.workflow_stage as enum ('SET_UP','REFRESH','BUILD','REVIEW','RELEASE');

create table public.organizations(id uuid primary key default gen_random_uuid(), name text not null, created_at timestamptz not null default now());
create table public.profiles(id uuid primary key references auth.users(id) on delete cascade, organization_id uuid not null references public.organizations(id), full_name text not null, role public.imeya_role not null default 'DEPARTMENT_HEAD', created_at timestamptz not null default now());
create table public.sbu_units(id uuid primary key default gen_random_uuid(), organization_id uuid not null references public.organizations(id), sbu_code varchar(20) not null, sbu_name varchar(100) not null, business_type varchar(30) not null check (business_type in ('HOTEL','RESTAURANT','CAFE','LAUNDRY','COMMISSARY','DORMTEL')), currency varchar(3) not null default 'PHP', is_active boolean not null default true, unique(organization_id,sbu_code));
create table public.departments(id uuid primary key default gen_random_uuid(), organization_id uuid not null references public.organizations(id), sbu_id uuid not null references public.sbu_units(id) on delete cascade, department_code text not null, department_name text not null, unique(sbu_id,department_code));
create table public.user_sbu_access(user_id uuid not null references public.profiles(id) on delete cascade, sbu_id uuid not null references public.sbu_units(id) on delete cascade, can_view boolean not null default true, can_edit boolean not null default false, primary key(user_id,sbu_id));
create table public.user_department_access(user_id uuid not null references public.profiles(id) on delete cascade, department_id uuid not null references public.departments(id) on delete cascade, can_view boolean not null default true, can_edit boolean not null default false, primary key(user_id,department_id));
create table public.chart_of_accounts(account_code varchar(20) primary key, account_name varchar(120) not null, parent_account varchar(20) references public.chart_of_accounts(account_code), financial_statement varchar(20) not null default 'P&L', category varchar(40) not null, usali_group varchar(50), normal_balance varchar(6) not null default 'DEBIT' check(normal_balance in ('DEBIT','CREDIT')), is_active boolean not null default true);
create table public.budget_versions(id uuid primary key default gen_random_uuid(), organization_id uuid not null references public.organizations(id), fiscal_year int not null, version_type public.budget_version not null, version_number int not null default 1, status text not null default 'DRAFT' check(status in ('DRAFT','IN_REVIEW','APPROVED','LOCKED','REJECTED')), created_by uuid not null references auth.users(id), created_at timestamptz not null default now(), unique(organization_id,fiscal_year,version_type,version_number));
create table public.budget_entries(id uuid primary key default gen_random_uuid(), organization_id uuid not null references public.organizations(id), sbu_id uuid not null references public.sbu_units(id), department_id uuid references public.departments(id), account_code varchar(20) not null references public.chart_of_accounts(account_code), budget_version_id uuid not null references public.budget_versions(id), fiscal_year int not null check(fiscal_year between 2000 and 2200), period_month int not null check(period_month between 1 and 12), version_type public.budget_version not null, version_number int not null default 1, budget_amount numeric(15,2) not null default 0, kpi_volume numeric(14,3), kpi_rate numeric(14,3), row_version bigint not null default 1, last_updated_by uuid references auth.users(id), updated_at timestamptz not null default now(), unique(sbu_id,department_id,account_code,fiscal_year,period_month,version_type,version_number));
create table public.driver_inputs(id uuid primary key default gen_random_uuid(), organization_id uuid not null references public.organizations(id), sbu_id uuid not null references public.sbu_units(id), fiscal_year int not null, period_month int not null check(period_month between 1 and 12), version_type public.budget_version not null, driver_key text not null, driver_value numeric(16,4) not null, updated_by uuid references auth.users(id), updated_at timestamptz not null default now(), unique(sbu_id,fiscal_year,period_month,version_type,driver_key));
create table public.intercompany_transactions(id uuid primary key default gen_random_uuid(), organization_id uuid not null references public.organizations(id), seller_sbu_id uuid not null references public.sbu_units(id), buyer_sbu_id uuid not null references public.sbu_units(id), account_code varchar(20) references public.chart_of_accounts(account_code), fiscal_year int not null, period_month int not null check(period_month between 1 and 12), amount numeric(15,2) not null check(amount>=0), reference_no text, status text not null default 'UNMATCHED' check(status in ('UNMATCHED','MATCHED','ELIMINATED')), created_by uuid references auth.users(id), created_at timestamptz not null default now(), check(seller_sbu_id<>buyer_sbu_id));
create table public.workflow_runs(id uuid primary key default gen_random_uuid(), organization_id uuid not null references public.organizations(id), fiscal_year int not null, sbu_id uuid references public.sbu_units(id), stage public.workflow_stage not null default 'SET_UP', status text not null default 'IN_PROGRESS', started_by uuid not null references auth.users(id), updated_at timestamptz not null default now());
create table public.approvals(id uuid primary key default gen_random_uuid(), organization_id uuid not null references public.organizations(id), workflow_run_id uuid not null references public.workflow_runs(id) on delete cascade, stage public.workflow_stage not null, decision text not null check(decision in ('APPROVED','REJECTED','RETURNED')), comments text, approved_by uuid not null references auth.users(id), created_at timestamptz not null default now());
create table public.audit_logs(id bigint generated always as identity primary key, organization_id uuid not null, table_name text not null, record_id uuid, operation text not null, actor_id uuid, old_data jsonb, new_data jsonb, changed_at timestamptz not null default now());
create table public.import_batches(id uuid primary key default gen_random_uuid(), organization_id uuid not null references public.organizations(id), sbu_id uuid references public.sbu_units(id), source_system text not null, source_file_name text, status text not null default 'STAGED', row_count int not null default 0, error_count int not null default 0, imported_by uuid references auth.users(id), created_at timestamptz not null default now());

create or replace function public.current_org_id() returns uuid language sql stable security definer set search_path=public as $$ select organization_id from public.profiles where id=auth.uid() $$;
create or replace function public.current_role() returns public.imeya_role language sql stable security definer set search_path=public as $$ select role from public.profiles where id=auth.uid() $$;
create or replace function public.can_access_sbu(target uuid, edit_required boolean default false) returns boolean language sql stable security definer set search_path=public as $$
 select exists(select 1 from public.user_sbu_access a where a.user_id=auth.uid() and a.sbu_id=target and (not edit_required or a.can_edit))
 or public.current_role() in ('SUPER_ADMIN','CORPORATE_FPA')
$$;
create or replace function public.audit_row() returns trigger language plpgsql security definer set search_path=public as $$
begin
 if tg_op='INSERT' then insert into public.audit_logs(organization_id,table_name,record_id,operation,actor_id,new_data) values(new.organization_id,tg_table_name,new.id,'INSERT',auth.uid(),to_jsonb(new)); return new;
 elsif tg_op='UPDATE' then insert into public.audit_logs(organization_id,table_name,record_id,operation,actor_id,old_data,new_data) values(new.organization_id,tg_table_name,new.id,'UPDATE',auth.uid(),to_jsonb(old),to_jsonb(new)); new.updated_at=now(); return new;
 else insert into public.audit_logs(organization_id,table_name,record_id,operation,actor_id,old_data) values(old.organization_id,tg_table_name,old.id,'DELETE',auth.uid(),to_jsonb(old)); return old; end if;
end $$;
create trigger budget_entries_audit after insert or update or delete on public.budget_entries for each row execute function public.audit_row();
create or replace function public.bump_budget_row_version() returns trigger language plpgsql as $$ begin if new.row_version<>old.row_version then raise exception 'row_version is managed by database'; end if; new.row_version=old.row_version+1; new.updated_at=now(); return new; end $$;
create trigger budget_entries_version before update on public.budget_entries for each row execute function public.bump_budget_row_version();

alter table public.organizations enable row level security;
alter table public.profiles enable row level security;
alter table public.sbu_units enable row level security;
alter table public.departments enable row level security;
alter table public.user_sbu_access enable row level security;
alter table public.user_department_access enable row level security;
alter table public.chart_of_accounts enable row level security;
alter table public.budget_versions enable row level security;
alter table public.budget_entries enable row level security;
alter table public.driver_inputs enable row level security;
alter table public.intercompany_transactions enable row level security;
alter table public.workflow_runs enable row level security;
alter table public.approvals enable row level security;
alter table public.audit_logs enable row level security;
alter table public.import_batches enable row level security;

create policy org_read on public.organizations for select using(id=public.current_org_id());
create policy profiles_org_read on public.profiles for select using(organization_id=public.current_org_id());
create policy profiles_self_update on public.profiles for update using(id=auth.uid()) with check(id=auth.uid() and organization_id=public.current_org_id());
create policy sbu_read on public.sbu_units for select using(organization_id=public.current_org_id() and (public.current_role() in ('SUPER_ADMIN','CORPORATE_FPA','AUDITOR') or public.can_access_sbu(id,false)));
create policy sbu_admin_write on public.sbu_units for all using(organization_id=public.current_org_id() and public.current_role() in ('SUPER_ADMIN','CORPORATE_FPA')) with check(organization_id=public.current_org_id() and public.current_role() in ('SUPER_ADMIN','CORPORATE_FPA'));
create policy dept_read on public.departments for select using(organization_id=public.current_org_id() and public.can_access_sbu(sbu_id,false));
create policy dept_admin_write on public.departments for all using(organization_id=public.current_org_id() and public.current_role() in ('SUPER_ADMIN','CORPORATE_FPA')) with check(organization_id=public.current_org_id() and public.current_role() in ('SUPER_ADMIN','CORPORATE_FPA'));
create policy access_admin_read on public.user_sbu_access for select using(user_id=auth.uid() or public.current_role() in ('SUPER_ADMIN','CORPORATE_FPA'));
create policy access_admin_write on public.user_sbu_access for all using(public.current_role() in ('SUPER_ADMIN','CORPORATE_FPA')) with check(public.current_role() in ('SUPER_ADMIN','CORPORATE_FPA'));
create policy dept_access_read on public.user_department_access for select using(user_id=auth.uid() or public.current_role() in ('SUPER_ADMIN','CORPORATE_FPA'));
create policy dept_access_admin on public.user_department_access for all using(public.current_role() in ('SUPER_ADMIN','CORPORATE_FPA')) with check(public.current_role() in ('SUPER_ADMIN','CORPORATE_FPA'));
create policy coa_read on public.chart_of_accounts for select using(auth.uid() is not null);
create policy coa_admin_write on public.chart_of_accounts for all using(public.current_role() in ('SUPER_ADMIN','CORPORATE_FPA')) with check(public.current_role() in ('SUPER_ADMIN','CORPORATE_FPA'));
create policy versions_read on public.budget_versions for select using(organization_id=public.current_org_id());
create policy versions_write on public.budget_versions for all using(organization_id=public.current_org_id() and public.current_role() in ('SUPER_ADMIN','CORPORATE_FPA','SBU_GM')) with check(organization_id=public.current_org_id() and public.current_role() in ('SUPER_ADMIN','CORPORATE_FPA','SBU_GM'));
create policy entries_read on public.budget_entries for select using(organization_id=public.current_org_id() and (public.current_role() in ('SUPER_ADMIN','CORPORATE_FPA','AUDITOR') or public.can_access_sbu(sbu_id,false)));
create policy entries_insert on public.budget_entries for insert with check(organization_id=public.current_org_id() and public.can_access_sbu(sbu_id,true) and exists(select 1 from public.budget_versions v where v.id=budget_version_id and v.status='DRAFT'));
create policy entries_update on public.budget_entries for update using(organization_id=public.current_org_id() and public.can_access_sbu(sbu_id,true) and exists(select 1 from public.budget_versions v where v.id=budget_version_id and v.status='DRAFT')) with check(organization_id=public.current_org_id() and public.can_access_sbu(sbu_id,true));
create policy entries_delete on public.budget_entries for delete using(organization_id=public.current_org_id() and public.current_role() in ('SUPER_ADMIN','CORPORATE_FPA') and exists(select 1 from public.budget_versions v where v.id=budget_version_id and v.status='DRAFT'));
create policy drivers_read on public.driver_inputs for select using(organization_id=public.current_org_id() and (public.current_role() in ('SUPER_ADMIN','CORPORATE_FPA','AUDITOR') or public.can_access_sbu(sbu_id,false)));
create policy drivers_write on public.driver_inputs for all using(organization_id=public.current_org_id() and public.can_access_sbu(sbu_id,true)) with check(organization_id=public.current_org_id() and public.can_access_sbu(sbu_id,true));
create policy interco_read on public.intercompany_transactions for select using(organization_id=public.current_org_id() and (public.current_role() in ('SUPER_ADMIN','CORPORATE_FPA','AUDITOR') or public.can_access_sbu(seller_sbu_id,false) or public.can_access_sbu(buyer_sbu_id,false)));
create policy interco_write on public.intercompany_transactions for all using(organization_id=public.current_org_id() and public.current_role() in ('SUPER_ADMIN','CORPORATE_FPA')) with check(organization_id=public.current_org_id() and public.current_role() in ('SUPER_ADMIN','CORPORATE_FPA'));
create policy workflow_read on public.workflow_runs for select using(organization_id=public.current_org_id());
create policy workflow_write on public.workflow_runs for all using(organization_id=public.current_org_id() and (public.current_role() in ('SUPER_ADMIN','CORPORATE_FPA') or (sbu_id is not null and public.can_access_sbu(sbu_id,true)))) with check(organization_id=public.current_org_id());
create policy approvals_read on public.approvals for select using(organization_id=public.current_org_id());
create policy approvals_write on public.approvals for insert with check(organization_id=public.current_org_id() and public.current_role() in ('SUPER_ADMIN','CORPORATE_FPA','SBU_GM'));
create policy audit_read on public.audit_logs for select using(organization_id=public.current_org_id() and public.current_role() in ('SUPER_ADMIN','CORPORATE_FPA','AUDITOR'));
create policy imports_read on public.import_batches for select using(organization_id=public.current_org_id());
create policy imports_write on public.import_batches for insert with check(organization_id=public.current_org_id() and public.current_role() in ('SUPER_ADMIN','CORPORATE_FPA'));
revoke update,delete,truncate on public.audit_logs from anon,authenticated;

-- Consolidation view: transaction-level intercompany eliminations are separately recorded;
-- do not subtract a single arbitrary group-wide amount from revenue and EBITDA.
create or replace view public.v_sbu_monthly_totals with (security_invoker=true) as
select organization_id,sbu_id,fiscal_year,period_month,version_type,
 sum(case when coa.category='REVENUE' then budget_amount else 0 end) as revenue,
 sum(case when coa.category='COS' then budget_amount else 0 end) as cost_of_sales,
 sum(case when coa.category='DIRECT_OPEX' then budget_amount else 0 end) as direct_opex,
 sum(case when coa.category='UNDISTRIBUTED' then budget_amount else 0 end) as undistributed_opex,
 sum(case when coa.category='FIXED' then budget_amount else 0 end) as fixed_charges,
 sum(case when coa.category='NONOP' then budget_amount else 0 end) as non_operating
from public.budget_entries be join public.chart_of_accounts coa using(account_code)
group by organization_id,sbu_id,fiscal_year,period_month,version_type;

-- Realtime updates for collaborative budget grid.
alter publication supabase_realtime add table public.budget_entries;
alter publication supabase_realtime add table public.driver_inputs;


-- ===== PLANNING MODULES MIGRATION =====

-- IMEYA planning extensions: headcount/payroll, CapEx, import mapping, cell locks.
-- Apply only after 001_imeya_core.sql.
create table public.payroll_plans(
 id uuid primary key default gen_random_uuid(), organization_id uuid not null references public.organizations(id),
 sbu_id uuid not null references public.sbu_units(id), department_id uuid references public.departments(id),
 fiscal_year int not null check(fiscal_year between 2000 and 2200), period_month int not null check(period_month between 1 and 12),
 position_title text not null, headcount numeric(10,2) not null default 0 check(headcount>=0),
 monthly_salary numeric(15,2) not null default 0 check(monthly_salary>=0), benefits_amount numeric(15,2) not null default 0,
 incentives_amount numeric(15,2) not null default 0, employer_costs numeric(15,2) not null default 0,
 version_type public.budget_version not null default 'ORIGINAL_BUDGET', created_by uuid references auth.users(id),
 updated_at timestamptz not null default now()
);
create table public.capex_plans(
 id uuid primary key default gen_random_uuid(), organization_id uuid not null references public.organizations(id),
 sbu_id uuid not null references public.sbu_units(id), fiscal_year int not null check(fiscal_year between 2000 and 2200),
 period_month int not null check(period_month between 1 and 12), project_name text not null,
 asset_category text, justification text, amount numeric(15,2) not null check(amount>=0),
 status text not null default 'DRAFT' check(status in ('DRAFT','IN_REVIEW','APPROVED','REJECTED')),
 created_by uuid references auth.users(id), updated_at timestamptz not null default now()
);
create table public.import_mappings(
 id uuid primary key default gen_random_uuid(), organization_id uuid not null references public.organizations(id),
 source_system text not null, source_account_code text not null, target_account_code varchar(20) not null references public.chart_of_accounts(account_code),
 created_by uuid references auth.users(id), created_at timestamptz not null default now(),
 unique(organization_id,source_system,source_account_code)
);
create table public.budget_cell_locks(
 id uuid primary key default gen_random_uuid(), organization_id uuid not null references public.organizations(id),
 sbu_id uuid not null references public.sbu_units(id), fiscal_year int not null, period_month int not null,
 account_code varchar(20) not null references public.chart_of_accounts(account_code), locked_by uuid not null references auth.users(id),
 locked_at timestamptz not null default now(), unique(sbu_id,fiscal_year,period_month,account_code)
);

alter table public.payroll_plans enable row level security;
alter table public.capex_plans enable row level security;
alter table public.import_mappings enable row level security;
alter table public.budget_cell_locks enable row level security;
create policy payroll_read on public.payroll_plans for select using(organization_id=public.current_org_id() and (public.current_role() in ('SUPER_ADMIN','CORPORATE_FPA','AUDITOR') or public.can_access_sbu(sbu_id,false)));
create policy payroll_write on public.payroll_plans for all using(organization_id=public.current_org_id() and public.can_access_sbu(sbu_id,true)) with check(organization_id=public.current_org_id() and public.can_access_sbu(sbu_id,true));
create policy capex_read on public.capex_plans for select using(organization_id=public.current_org_id() and (public.current_role() in ('SUPER_ADMIN','CORPORATE_FPA','AUDITOR') or public.can_access_sbu(sbu_id,false)));
create policy capex_write on public.capex_plans for all using(organization_id=public.current_org_id() and public.can_access_sbu(sbu_id,true)) with check(organization_id=public.current_org_id() and public.can_access_sbu(sbu_id,true));
create policy import_mapping_admin on public.import_mappings for all using(organization_id=public.current_org_id() and public.current_role() in ('SUPER_ADMIN','CORPORATE_FPA')) with check(organization_id=public.current_org_id() and public.current_role() in ('SUPER_ADMIN','CORPORATE_FPA'));
create policy cell_lock_read on public.budget_cell_locks for select using(organization_id=public.current_org_id() and public.can_access_sbu(sbu_id,false));
create policy cell_lock_admin on public.budget_cell_locks for all using(organization_id=public.current_org_id() and public.current_role() in ('SUPER_ADMIN','CORPORATE_FPA')) with check(organization_id=public.current_org_id() and public.current_role() in ('SUPER_ADMIN','CORPORATE_FPA'));

create trigger payroll_plans_audit after insert or update or delete on public.payroll_plans for each row execute function public.audit_row();
create trigger capex_plans_audit after insert or update or delete on public.capex_plans for each row execute function public.audit_row();

