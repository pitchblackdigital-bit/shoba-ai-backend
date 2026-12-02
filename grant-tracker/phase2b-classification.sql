create table shoba_private.candidate_rules (
 dimension text not null, tag text not null, pattern text not null, primary key(dimension,tag)
);
alter table shoba_private.candidate_rules enable row level security;
revoke all on shoba_private.candidate_rules from public,anon,authenticated;
insert into shoba_private.candidate_rules values
('type','grant','\m(grants?|subventions?)\M'),
('type','loan','\m(loans?|prêts?|financement remboursable)\M'),
('type','tax_credit','\m(tax credits?|crédits? d.impôt)\M'),
('type','contribution','\m(contributions?)\M'),
('type','subsidy','\m(subsid(y|ies)|wage subsidies)\M'),
('type','training','\m(training|formation|mentoring|coaching)\M'),
('purpose','hiring','\m(hiring|hire|recruitment|wage|employment|embauche)\M'),
('purpose','startup','\m(startup|start-up|starting a business|démarrage)\M'),
('purpose','equipment','\m(equipment|machinery|équipement)\M'),
('purpose','marketing','\m(marketing|commercialisation|advertising)\M'),
('purpose','technology','\m(technology|digital|technologie|numérique)\M'),
('purpose','export','\m(exports?|exporting|exportation)\M'),
('purpose','research','\m(research|innovation|recherche|R&D)\M'),
('industry','agriculture','\m(agriculture|farming|agricultural|agricole)\M'),
('industry','manufacturing','\m(manufacturing|manufacturers?|fabrication)\M'),
('industry','tourism','\m(tourism|hospitality|tourisme)\M'),
('industry','technology','\m(technology|technologie|software)\M'),
('industry','arts','\m(arts|artists?|culture|cultural|artistes?)\M'),
('applicant','small_business','\m(small businesses|small business|SMEs?|PME)\M'),
('applicant','nonprofit','\m(nonprofit|non-profit|not-for-profit|sans but lucratif)\M'),
('applicant','indigenous','\m(Indigenous|First Nations|Métis|Inuit|autochtones?)\M'),
('applicant','women','\m(women|female|femmes)\M'),
('applicant','youth','\m(youth|young entrepreneurs|jeunes)\M'),
('applicant','black_entrepreneurs','\m(Black entrepreneurs|Black-owned|entrepreneurs noirs)\M'),
('region','ON','\m(Ontario)\M'),('region','QC','\m(Quebec|Québec)\M'),('region','BC','\m(British Columbia|Colombie-Britannique)\M'),('region','AB','\m(Alberta)\M'),('region','MB','\m(Manitoba)\M'),('region','SK','\m(Saskatchewan)\M'),('region','NB','\m(New Brunswick|Nouveau-Brunswick)\M'),('region','NS','\m(Nova Scotia|Nouvelle-Écosse)\M'),('region','PE','\m(Prince Edward Island|Île-du-Prince-Édouard)\M'),('region','NL','\m(Newfoundland|Labrador|Terre-Neuve)\M'),('region','YT','\m(Yukon)\M'),('region','NT','\m(Northwest Territories|Territoires du Nord-Ouest)\M'),('region','NU','\m(Nunavut)\M');
create view shoba_private.candidate_matches with (security_invoker=true) as
select c.dataset,c.source_row,r.dimension,r.tag,r.pattern as matched_rule
from shoba_private.funding_candidates c cross join shoba_private.candidate_rules r
where concat_ws(' ',c.raw_record->>'title_en',c.raw_record->>'title_fr',c.raw_record->>'short_en',c.raw_record->>'short_fr',c.raw_record->>'long_en',c.raw_record->>'long_fr') ~* r.pattern;
revoke all on shoba_private.candidate_matches from public,anon,authenticated;
create table shoba_private.verification_evidence (
 dataset text not null, source_row integer not null, checked_at timestamptz not null default now(),
 official_url text not null check(official_url ~ '^https://'),
 availability text not null check(availability in ('open','ongoing','closed','upcoming','unknown')),
 evidence_excerpt text not null check(length(trim(evidence_excerpt))>0),
 reviewer text not null check(length(trim(reviewer))>0),
 primary key(dataset,source_row,checked_at),
 foreign key(dataset,source_row) references shoba_private.funding_candidates(dataset,source_row)
);
alter table shoba_private.verification_evidence enable row level security;
revoke all on shoba_private.verification_evidence from public,anon,authenticated;
create view shoba_private.verification_queue with (security_invoker=true) as
select c.dataset,c.source_row,c.raw_record->>'title_en' as title,coalesce(nullif(c.raw_record->>'url_en',''),nullif(c.raw_record->>'url_fr','')) as candidate_url,
case when coalesce(nullif(c.raw_record->>'url_en',''),nullif(c.raw_record->>'url_fr','')) is null then 'source_missing' else 'review_required' end as next_action
from shoba_private.funding_candidates c where c.review_state='pending';
revoke all on shoba_private.verification_queue from public,anon,authenticated;