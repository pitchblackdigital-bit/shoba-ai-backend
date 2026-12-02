create view public.available_funding with (security_invoker=true) as select * from public.funding_opportunities where review_state='verified' and verified_at >= now()-interval '7 days' and status in ('open','ongoing') and (deadline_at is null or deadline_at>now()) and nullif(trim(evidence),'') is not null;
revoke all on public.available_funding from public,anon,authenticated;
grant select on public.available_funding to anon,authenticated;
create view public.available_funding_counts with (security_invoker=true) as select funding_type,count(*) as opportunity_count from public.available_funding group by funding_type;
revoke all on public.available_funding_counts from public,anon,authenticated;
grant select on public.available_funding_counts to anon,authenticated;