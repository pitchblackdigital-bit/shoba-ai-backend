create table shoba_private.source_checks (
dataset text not null, source_row integer not null, checked_at timestamptz not null default now(), url text not null, http_status integer, outcome text not null check(outcome in ('reachable','redirect','http_error','network_error','unsupported_host')), primary key(dataset,source_row,checked_at), foreign key(dataset,source_row) references shoba_private.funding_candidates(dataset,source_row));
alter table shoba_private.source_checks enable row level security;
revoke all on shoba_private.source_checks from public,anon,authenticated;
grant usage on schema shoba_private to service_role;
grant select on shoba_private.funding_candidates, shoba_private.verification_queue, shoba_private.source_checks to service_role;
grant insert on shoba_private.source_checks to service_role;
create function public.shoba_check_batch() returns table(dataset text,source_row integer,candidate_url text) language sql security invoker set search_path='' as $$ select q.dataset,q.source_row,q.candidate_url from shoba_private.verification_queue q where q.candidate_url ~ '^https://' and not exists(select 1 from shoba_private.source_checks s where s.dataset=q.dataset and s.source_row=q.source_row and s.checked_at>now()-interval '7 days') order by q.source_row limit 5 $$;
revoke all on function public.shoba_check_batch() from public,anon,authenticated;
grant execute on function public.shoba_check_batch() to service_role;
create function public.shoba_record_source_check(p_dataset text,p_row integer,p_url text,p_status integer,p_outcome text) returns void language sql security invoker set search_path='' as $$ insert into shoba_private.source_checks(dataset,source_row,url,http_status,outcome) select p_dataset,p_row,p_url,p_status,p_outcome where exists(select 1 from shoba_private.verification_queue q where q.dataset=p_dataset and q.source_row=p_row and q.candidate_url=p_url) $$;
revoke all on function public.shoba_record_source_check(text,integer,text,integer,text) from public,anon,authenticated;
grant execute on function public.shoba_record_source_check(text,integer,text,integer,text) to service_role;