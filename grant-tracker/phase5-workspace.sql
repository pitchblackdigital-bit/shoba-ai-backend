create table public.shoba_business_profiles (
user_id uuid primary key default auth.uid() references auth.users(id) on delete cascade,
business_name text check(char_length(business_name)<=200),
province text check(province in ('AB','BC','MB','NB','NL','NS','NT','NU','ON','PE','QC','SK','YT')),
industry text check(char_length(industry)<=200),
operates_in_canada boolean, annual_revenue_cad numeric check(annual_revenue_cad>=0),
farming_business boolean, employer_type text check(employer_type in ('private','nonprofit','public','other')),
private_full_time_employees integer check(private_full_time_employees>=0),
funding_purpose text check(char_length(funding_purpose)<=1000),
created_at timestamptz not null default now()
);
create table public.shoba_application_tasks (
user_id uuid not null default auth.uid(), opportunity_id uuid not null, task_id uuid not null default gen_random_uuid(),
label text not null check(char_length(trim(label)) between 1 and 200), completed boolean not null default false,
due_on date, created_at timestamptz not null default now(),
primary key(user_id,opportunity_id,task_id),
foreign key(user_id,opportunity_id) references public.saved_funding(user_id,opportunity_id) on delete cascade
);
alter table public.shoba_business_profiles enable row level security;
alter table public.shoba_application_tasks enable row level security;
revoke all on public.shoba_business_profiles,public.shoba_application_tasks from public,anon,authenticated;
grant select,insert,update,delete on public.shoba_business_profiles,public.shoba_application_tasks to authenticated;
create policy profile_owner on public.shoba_business_profiles for all to authenticated using ((select auth.uid())=user_id) with check ((select auth.uid())=user_id);
create policy task_owner on public.shoba_application_tasks for all to authenticated using ((select auth.uid())=user_id) with check ((select auth.uid())=user_id);
create function public.shoba_assess_my_funding(p_id uuid) returns jsonb language sql stable security invoker set search_path='' as $$
select public.shoba_assess_eligibility(p_id,coalesce((select jsonb_strip_nulls(jsonb_build_object('operates_in_canada',operates_in_canada,'annual_revenue_cad',annual_revenue_cad,'farming_business',farming_business,'employer_type',employer_type,'private_full_time_employees',private_full_time_employees)) from public.shoba_business_profiles where user_id=(select auth.uid())), '{}'::jsonb))
$$;
revoke all on function public.shoba_assess_my_funding(uuid) from public,anon,authenticated;
grant execute on function public.shoba_assess_my_funding(uuid) to authenticated;
create view public.shoba_my_workspace with (security_invoker=true) as
select s.user_id,s.opportunity_id,s.stage,s.created_at,a.title,a.funding_type,a.deadline_at,a.official_url,(a.id is not null) as currently_available,
(select count(*) from public.shoba_application_tasks t where t.user_id=s.user_id and t.opportunity_id=s.opportunity_id) as task_count,
(select count(*) from public.shoba_application_tasks t where t.user_id=s.user_id and t.opportunity_id=s.opportunity_id and t.completed) as completed_task_count
from public.saved_funding s left join public.available_funding a on a.id=s.opportunity_id where s.user_id=(select auth.uid());
revoke all on public.shoba_my_workspace from public,anon,authenticated;
grant select on public.shoba_my_workspace to authenticated;