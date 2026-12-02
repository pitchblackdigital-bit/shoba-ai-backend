create function public.shoba_search_funding(p_query text default '',p_type text default null,p_jurisdiction text default null,p_limit integer default 20,p_offset integer default 0)
returns setof public.available_funding language sql stable security invoker set search_path='' as $$
select a.* from public.available_funding a
where (p_type is null or a.funding_type=p_type)
and (p_jurisdiction is null or lower(a.jurisdiction)=lower(p_jurisdiction) or lower(a.jurisdiction) in ('federal','canada','national'))
and (nullif(trim(p_query),'') is null or to_tsvector('english',concat_ws(' ',a.title,a.eligibility,a.funding_type,a.jurisdiction)) @@ websearch_to_tsquery('english',left(p_query,300)))
order by case when nullif(trim(p_query),'') is not null then ts_rank(to_tsvector('english',concat_ws(' ',a.title,a.eligibility,a.funding_type,a.jurisdiction)),websearch_to_tsquery('english',left(p_query,300))) else 0 end desc,a.deadline_at asc nulls last,a.id
limit least(greatest(coalesce(p_limit,20),1),50) offset greatest(coalesce(p_offset,0),0)
$$;
revoke all on function public.shoba_search_funding(text,text,text,integer,integer) from public;
grant execute on function public.shoba_search_funding(text,text,text,integer,integer) to anon,authenticated;