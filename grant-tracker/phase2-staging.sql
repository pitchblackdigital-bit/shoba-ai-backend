create schema if not exists shoba_private;
revoke all on schema shoba_private from public, anon, authenticated;
create table shoba_private.funding_candidates (
 dataset text not null, source_row integer not null check(source_row>=2),
 raw_record jsonb not null, imported_at timestamptz not null default now(),
 review_state text not null default 'pending' check(review_state in ('pending','verified','rejected')),
 primary key(dataset,source_row)
);
alter table shoba_private.funding_candidates enable row level security;
revoke all on shoba_private.funding_candidates from public, anon, authenticated;
create index funding_candidate_review_idx on shoba_private.funding_candidates(review_state);
