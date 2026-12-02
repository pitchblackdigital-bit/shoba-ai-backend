create table public.funding_sources (
 id uuid primary key default gen_random_uuid(),
 name text not null, jurisdiction text not null,
 url text not null unique check (url ~ '^https://'),
 verified_at timestamptz not null, source_type text not null default 'government_directory'
);
create table public.funding_opportunities (
 id uuid primary key default gen_random_uuid(),
 source_id uuid not null references public.funding_sources(id),
 title text not null, official_url text not null check (official_url ~ '^https://'),
 funding_type text not null check (funding_type in ('grant','loan','tax_credit','contribution','other','unknown')),
 jurisdiction text not null, eligibility text, amount_min_cad numeric check(amount_min_cad >= 0), amount_max_cad numeric check(amount_max_cad >= 0),
 deadline_at timestamptz, status text not null default 'unknown' check(status in ('open','closed','upcoming','ongoing','unknown')),
 evidence text, verified_at timestamptz, review_state text not null default 'pending' check(review_state in ('pending','verified','rejected')),
 unique(source_id,official_url), check(amount_max_cad >= amount_min_cad),
 check(review_state <> 'verified' or (verified_at is not null and nullif(trim(evidence),'') is not null))
);
create table public.saved_funding (
 user_id uuid not null references auth.users(id) on delete cascade,
 opportunity_id uuid not null references public.funding_opportunities(id),
 stage text not null default 'saved' check(stage in ('saved','preparing','applied','archived')),
 created_at timestamptz not null default now(), primary key(user_id,opportunity_id)
);
create index funding_opportunities_search_idx on public.funding_opportunities using gin(to_tsvector('english',title));
alter table public.funding_sources enable row level security;
alter table public.funding_opportunities enable row level security;
alter table public.saved_funding enable row level security;
revoke all on public.funding_sources, public.funding_opportunities, public.saved_funding from public, anon, authenticated;
grant select on public.funding_sources, public.funding_opportunities to anon, authenticated;
grant select,insert,update,delete on public.saved_funding to authenticated;
grant select,insert,update,delete on public.funding_sources, public.funding_opportunities, public.saved_funding to service_role;
create policy source_read on public.funding_sources for select to anon,authenticated using (true);
create policy opportunity_read on public.funding_opportunities for select to anon,authenticated using (review_state='verified' and verified_at >= now()-interval '7 days');
create policy saved_owner on public.saved_funding for all to authenticated using ((select auth.uid())=user_id) with check ((select auth.uid())=user_id);
insert into public.funding_sources(name,jurisdiction,url,verified_at) values
('Government of Canada Grants and Funding','Canada','https://www.canada.ca/en/government/grants-funding.html',now()),
('Innovation, Science and Economic Development Canada','Canada','https://ised-isde.canada.ca/site/ised/en/supports-for-business',now()),
('Ontario Funding Opportunities','Ontario','https://www.ontario.ca/page/available-funding-opportunities-ontario-government',now()),
('Employment and Social Development Canada','Canada','https://www.canada.ca/en/employment-social-development/services/funding/programs.html',now());
