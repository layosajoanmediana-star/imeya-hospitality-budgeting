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
