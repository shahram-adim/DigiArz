-- DRAFT ONLY: verified source ticker aliases for Kifpool ETNM and legacy Gains Network GNS.
-- Based on a read-only snapshot of the current Production function definition.
-- Do not apply to Production without owner approval and a reviewed migration/rollback plan.

CREATE OR REPLACE FUNCTION public.process_iran_exchange_asset_sync()
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare v_ingested integer := 0; v_processed integer := 0;
begin
 with resp as (
  select q.exchange,q.request_id,private.try_parse_jsonb(r.content) j,r.status_code,r.error_msg
  from public.exchange_asset_sync_requests q join net._http_response r on r.id=q.request_id
  where q.processed_at is null and r.status_code=200 and r.content is not null and private.try_parse_jsonb(r.content) is not null
 ), rows as (
  select 'nobitex'::text exchange,upper(x->>'coin') market_symbol,upper(x->>'coin') base_symbol,null::text quote_symbol,x->>'name' asset_name,'https://apiv2.nobitex.ir/v2/options'::text source_url,x source_payload,true is_active
  from resp r cross join lateral jsonb_array_elements(r.j->'coins') x where r.exchange='nobitex' and x->>'coin' is not null
  union all
  select 'wallex',e.key,upper(e.value->>'baseAsset'),upper(e.value->>'quoteAsset'),coalesce(e.value->>'enBaseAsset',e.value->>'faBaseAsset'),'https://api.wallex.ir/v1/markets',e.value,true
  from resp r cross join lateral jsonb_each(r.j->'result'->'symbols') e where r.exchange='wallex'
  union all
  select 'tabdeal',upper(e.key||'_'||q.key),upper(e.key),upper(q.key),e.key,'https://api-web.tabdeal.org/r/plots/currencies/dynamic-info/',q.value,true
  from resp r cross join lateral jsonb_each(r.j->'currencies') e cross join lateral jsonb_each(e.value) q where r.exchange='tabdeal'
  union all
  select 'ompfinex',upper(x->>'symbol'),upper(x->>'baseCurrencyId'),upper(x->>'quoteCurrencyId'),null::text,'https://api.ompfinex.com/v2/market',x,coalesce(x->>'status'='LISTED',true)
  from resp r cross join lateral jsonb_array_elements(r.j->'data') x where r.exchange='ompfinex' and x->>'baseCurrencyId' is not null
  union all
  select 'exir',upper(e.key),upper(split_part(e.key,'-',1)),upper(split_part(e.key,'-',2)),split_part(e.key,'-',1),'https://api.exir.io/v2/ticker/all',e.value,true
  from resp r cross join lateral jsonb_each(r.j) e where r.exchange='exir' and position('-' in e.key)>0
  union all
  select 'abantether',upper(x->>'symbol'),upper(x->>'symbol'),null::text,x->>'name','https://api.abantether.ir/api/v2/manager/coins',x,coalesce((x->>'is_active')::boolean,true)
  from resp r cross join lateral jsonb_array_elements(r.j->'data') x where r.exchange='abantether' and x->>'coin_type'='COIN'
  union all
  -- Preserve the live Production Kifpool headerCoins ingestion path.
  -- These are catalog rows only; the quarantine below prevents synthetic IRT markets.
  select 'kifpool',upper(x->>'symbol'),upper(x->>'symbol'),'IRT'::text,coalesce(x->>'name',x->>'title'),'https://kifpool.me/api/graphql',x,true
  from resp r cross join lateral jsonb_array_elements(r.j->'data'->'coinList'->'coins') x
  where r.exchange='kifpool' and r.j->'errors' is null
    and length(coalesce(x->>'symbol','')) between 1 and 20
    and left(x->>'symbol',1) ~ '^[A-Za-z]'
    and x->>'symbol' !~ '[^A-Za-z0-9]'
 )
 insert into public.exchange_asset_observations(exchange,market_symbol,base_symbol,quote_symbol,asset_name,source_url,source_payload,is_active,last_seen_at)
 select d.exchange,d.market_symbol,d.base_symbol,d.quote_symbol,d.asset_name,d.source_url,d.source_payload,d.is_active,now()
 from (
  select distinct on (exchange,market_symbol) exchange,market_symbol,base_symbol,quote_symbol,asset_name,source_url,source_payload,is_active
  from rows where market_symbol is not null and base_symbol is not null
  order by exchange,market_symbol,(asset_name is not null) desc
 ) d
 on conflict(exchange,market_symbol) do update set base_symbol=excluded.base_symbol,quote_symbol=excluded.quote_symbol,
 asset_name=coalesce(excluded.asset_name,public.exchange_asset_observations.asset_name),source_payload=excluded.source_payload,is_active=excluded.is_active,last_seen_at=now()
 WHERE public.exchange_asset_observations.base_symbol IS DISTINCT FROM EXCLUDED.base_symbol
    OR public.exchange_asset_observations.quote_symbol IS DISTINCT FROM EXCLUDED.quote_symbol
    OR public.exchange_asset_observations.asset_name IS DISTINCT FROM COALESCE(EXCLUDED.asset_name,public.exchange_asset_observations.asset_name)
    OR public.exchange_asset_observations.source_payload IS DISTINCT FROM EXCLUDED.source_payload
    OR public.exchange_asset_observations.is_active IS DISTINCT FROM EXCLUDED.is_active
    OR public.exchange_asset_observations.last_seen_at IS NULL
    OR public.exchange_asset_observations.last_seen_at < now() - interval '30 minutes';
 get diagnostics v_ingested=row_count;
 -- Kifpool headerCoins is a coin catalog, not a market feed. Quarantine
 -- historical synthetic symbol/IRT observations before the matcher runs.
 -- Keep source_payload for audit; do not delete curated listings or demo pairs.
 update public.exchange_asset_observations o
 set is_active=false,coingecko_id=null,match_status='pending'
 where o.exchange='kifpool'
   and o.is_active is true
   and o.market_symbol=o.base_symbol
   and o.quote_symbol='IRT'
   and o.source_payload ? 'nameId';
 update public.exchange_asset_sync_requests q set processed_at=now(),http_status=r.status_code,error_message=case when r.status_code=200 and private.try_parse_jsonb(r.content) is null then 'Invalid JSON response; skipped safely and will retry on next scheduled sync' else left(r.error_msg,500) end
 from net._http_response r where r.id=q.request_id and q.processed_at is null;
 get diagnostics v_processed=row_count;
 with arzinja_exact as (
  select o.id,ca.coingecko_id
  from public.exchange_asset_observations o
  join public.crypto_assets ca
    on ca.is_active is true
   and upper(ca.symbol)=upper(o.base_symbol)
   and (
     ca.coingecko_id=o.source_payload->o.market_symbol->>'baseAssetSlug'
     or exists (
       select 1 from (values ('avalanche','avalanche-2','AVAX'),
      ('binance-coin','binancecoin','BNB'),
      ('near-protocol','near','NEAR'),
      ('pe-pe','pepe','PEPE'),
      ('pol','polygon-ecosystem-token','POL'),
      ('shiba','shiba-inu','SHIB')) as slug_alias(source_slug,coingecko_id,base_symbol)
       where slug_alias.source_slug=o.source_payload->o.market_symbol->>'baseAssetSlug'
         and slug_alias.coingecko_id=ca.coingecko_id
         and slug_alias.base_symbol=upper(o.base_symbol)
     )
   )
  where o.exchange='arzinja' and o.is_active is true
 ), kifpool_exact as (
  select o.id,ca.coingecko_id
  from public.exchange_asset_observations o join public.crypto_assets ca
   on ca.is_active is true
   and (
    upper(ca.symbol)=upper(o.base_symbol)
    or (o.exchange='kifpool' and o.base_symbol='ETNM' and ca.coingecko_id='electroneum')
    or (o.exchange='kifpool' and o.base_symbol='GNS' and ca.coingecko_id='gains-network')
   )
   and (
    (
     ca.coingecko_id=o.source_payload->>'nameId'
     and (
      regexp_replace(lower(o.asset_name),'[^a-z0-9]','','g')=regexp_replace(lower(ca.name),'[^a-z0-9]','','g')
      or exists (
       select 1
       from (values
        ('adex','adex','heyaura'),
        ('crypto-com-chain','cryptocomcoin','cronos'),
        ('elrond-erd-2','elrond','multiversx'),
        ('blockstack','blockstack','stacks'),
        ('the-open-network','gram','gramprevtoncoin'),
        ('frax','frax','legacyfraxdollar'),
        ('kishu-inu','kishu','kishuinu'),
        ('centrifuge','centrifuge','centrifugeold'),
        ('jupiter','jupiter','jupiterproject'),
        ('apriori','apriori','capricorn'),
        ('avantis','avantis','veranta'),
        ('assemble-protocol','assembleprotocol','assembleai'),
        ('certik','certik','shentu'),
        ('everdome','everdome','humainweb3'),
        ('ankr','ankr','ankrnetwork'),
        ('band-protocol','bandprotocol','band'),
        ('binancecoin','binancecoin','bnb'),
        ('superfarm','superfarm','superverse'),
        ('busy-dao','busydao','busy'),
        ('dtec-token','dtec','dtectoken'),
        ('dusk-network','dusknetwork','dusk'),
        ('farcana','farcana','farlabs'),
        ('ftx-token','ftxtoken','ftx'),
        ('gme','gmeonsol','gme'),
        ('gamee','gmee','gamee'),
        ('stepn','stepn','gmt'),
        ('mx-token','mxtoken','mx'),
        ('nodecoin','nodecoin','nodepay'),
        ('near','near','nearprotocol'),
        ('apenft','apenft','ainft'),
        ('noot-noot','noot','nootnoot'),
        ('origin-protocol','originprotocol','origintoken'),
        ('ondo-finance','ondofinance','ondo'),
        ('subsquid','subsquid','sqd'),
        ('tokocrypto','tokotoken','tokocrypto'),
        ('usd-coin','usdcoin','usdc'),
        ('vapor-wallet','vaporwallet','vaporfund'),
        ('zignaly','zignaly','zigfinance'),
        (chr(48)||chr(120),chr(48)||chr(120),chr(48)||chr(120)||'protocol')
       ) as aliases(coingecko_id,legacy_name,current_name)
       where aliases.coingecko_id=ca.coingecko_id
        and aliases.legacy_name=regexp_replace(lower(o.asset_name),'[^a-z0-9]','','g')
        and aliases.current_name=regexp_replace(lower(ca.name),'[^a-z0-9]','','g')
      )
     )
    )
    or exists (
     select 1
     from (values
      ('arpa-chain','arpa','arpachain','arpa')
     ) as legacy_ids(source_id,coingecko_id,legacy_name,current_name)
     where legacy_ids.source_id=o.source_payload->>'nameId'
      and legacy_ids.coingecko_id=ca.coingecko_id
      and legacy_ids.legacy_name=regexp_replace(lower(o.asset_name),'[^a-z0-9]','','g')
      and legacy_ids.current_name=regexp_replace(lower(ca.name),'[^a-z0-9]','','g')
    )
    or (
      o.exchange='kifpool'
      and o.base_symbol='GNS'
      and ca.coingecko_id='gains-network'
      and regexp_replace(lower(o.asset_name),'[^a-z0-9]','','g')='gainsnetwork'
      and regexp_replace(lower(ca.name),'[^a-z0-9]','','g')='gains'
    )
   )
  where o.exchange='kifpool' and o.is_active is true and o.asset_name is not null and nullif(o.source_payload->>'nameId','') is not null
 ), ordinary_candidates as (
  select o.id,ca.coingecko_id,count(ca.coingecko_id) over(partition by o.id) candidate_count
  from public.exchange_asset_observations o join public.crypto_assets ca on ca.is_active is true
   and (upper(ca.symbol)=upper(o.base_symbol) or (o.exchange='abantether' and o.base_symbol='GNS' and ca.coingecko_id='gains-network'))
  where o.is_active is true and o.asset_name is not null
   and not (o.exchange='arzinja' and exists(select 1 from arzinja_exact ax where ax.id=o.id))
   and (o.exchange<>'kifpool' or not exists(select 1 from kifpool_exact k where k.id=o.id))
   and (
    (
     o.exchange='kifpool'
     and exists (
      select 1 from public.crypto_assets exact_ca
      where upper(exact_ca.symbol)=upper(o.base_symbol) and exact_ca.is_active is true
       and regexp_replace(lower(o.asset_name),'[^a-z0-9]','','g')=regexp_replace(lower(exact_ca.name),'[^a-z0-9]','','g')
     )
     and regexp_replace(lower(o.asset_name),'[^a-z0-9]','','g')=regexp_replace(lower(ca.name),'[^a-z0-9]','','g')
    )
    or (
     not (
      o.exchange='kifpool'
      and exists (
       select 1 from public.crypto_assets exact_ca
       where upper(exact_ca.symbol)=upper(o.base_symbol) and exact_ca.is_active is true
        and regexp_replace(lower(o.asset_name),'[^a-z0-9]','','g')=regexp_replace(lower(exact_ca.name),'[^a-z0-9]','','g')
      )
     )
     and (
      regexp_replace(lower(o.asset_name),'[^a-z0-9]','','g')=regexp_replace(lower(ca.name),'[^a-z0-9]','','g')
      or (length(regexp_replace(lower(o.asset_name),'[^a-z0-9]','','g'))>=5 and length(regexp_replace(lower(ca.name),'[^a-z0-9]','','g'))>=5
       and (regexp_replace(lower(o.asset_name),'[^a-z0-9]','','g') like '%'||regexp_replace(lower(ca.name),'[^a-z0-9]','','g')||'%'
        or regexp_replace(lower(ca.name),'[^a-z0-9]','','g') like '%'||regexp_replace(lower(o.asset_name),'[^a-z0-9]','','g')||'%'))
     )
    )
   )
 ), all_candidates as (
  select id,coingecko_id,1::bigint candidate_count from arzinja_exact
  union all select id,coingecko_id,1::bigint candidate_count from kifpool_exact
  union all select id,coingecko_id,candidate_count from ordinary_candidates
 ), chosen as (
  select id,min(coingecko_id) filter(where candidate_count=1) coingecko_id,max(candidate_count) candidate_count
  from all_candidates group by id
 )
 update public.exchange_asset_observations o set coingecko_id=c.coingecko_id,
  match_status=case when c.candidate_count=1 then 'matched' when c.candidate_count>1 then 'ambiguous' else 'pending' end
 from chosen c where o.id=c.id
  and (
    o.coingecko_id IS DISTINCT FROM c.coingecko_id
    OR o.match_status IS DISTINCT FROM CASE
      WHEN c.candidate_count=1 THEN 'matched'
      WHEN c.candidate_count>1 THEN 'ambiguous'
      ELSE 'pending'
    END
  );
 update public.exchange_asset_observations o set coingecko_id=null,match_status='unmatched'
 where o.is_active is true and o.asset_name is not null
  and not exists(select 1 from public.crypto_assets ca where upper(ca.symbol)=upper(o.base_symbol) and ca.is_active is true)
  and not (o.exchange='kifpool' and exists(
   select 1 from public.crypto_assets ca
   where ca.coingecko_id=o.source_payload->>'nameId' and ca.is_active is true
    and regexp_replace(lower(o.asset_name),'[^a-z0-9]','','g')=regexp_replace(lower(ca.name),'[^a-z0-9]','','g')
  ))
  and not (
   o.exchange='arzinja' and exists (
    select 1 from public.crypto_assets ca
    where ca.is_active is true and upper(ca.symbol)=upper(o.base_symbol)
     and (
      ca.coingecko_id=o.source_payload->o.market_symbol->>'baseAssetSlug'
      or exists (
       select 1 from (values ('avalanche','avalanche-2','AVAX'),
      ('binance-coin','binancecoin','BNB'),
      ('near-protocol','near','NEAR'),
      ('pe-pe','pepe','PEPE'),
      ('pol','polygon-ecosystem-token','POL'),
      ('shiba','shiba-inu','SHIB')) as slug_alias(source_slug,coingecko_id,base_symbol)
       where slug_alias.source_slug=o.source_payload->o.market_symbol->>'baseAssetSlug'
        and slug_alias.coingecko_id=ca.coingecko_id
        and slug_alias.base_symbol=upper(o.base_symbol)
      )
     )
   )
  )
  and not (
   o.exchange in ('abantether','kifpool') and o.base_symbol='GNS'
   and exists (
    select 1 from public.crypto_assets ca
    where ca.coingecko_id='gains-network' and ca.is_active is true
     and regexp_replace(lower(o.asset_name),'[^a-z0-9]','','g')='gainsnetwork'
     and regexp_replace(lower(ca.name),'[^a-z0-9]','','g')='gains'
   )
  )
  and (o.coingecko_id IS NOT NULL OR o.match_status IS DISTINCT FROM 'unmatched');
 return jsonb_build_object('processed_requests',v_processed,'upserted_rows',v_ingested);
end;
$function$;

-- Keep the duplicate-ticker guard except for this evidence-backed legacy GNS alias.
-- The existing curated-listing uniqueness trigger still prevents a second GAINS listing,
-- and the demo-pair collision guard remains unchanged.
CREATE OR REPLACE FUNCTION private.auto_list_verified_exchange_asset()
 RETURNS trigger
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
begin
 if new.match_status='matched'
    and new.is_active is true
    and new.coingecko_id is not null
    and (
      tg_op='INSERT'
      or old.match_status is distinct from new.match_status
      or old.coingecko_id is distinct from new.coingecko_id
      or old.is_active is distinct from new.is_active
    )
 then
  insert into public.admin_market_listings(coingecko_id,added_by)
  select ca.coingecko_id,null::uuid from public.crypto_assets ca
  where ca.coingecko_id=new.coingecko_id and ca.is_active is true
    and ca.current_price_usd>0 and ca.last_updated>=now()-interval '24 hours'
    and (
      (select count(*) from public.crypto_assets c2 where c2.is_active is true and upper(c2.symbol)=upper(ca.symbol))=1
      or (
        new.exchange in ('abantether','kifpool')
        and new.base_symbol='GNS'
        and new.coingecko_id='gains-network'
        and regexp_replace(lower(new.asset_name),'[^a-z0-9]','','g')='gainsnetwork'
      )
      or (
        new.exchange='arzinja'
        and (
          new.coingecko_id=new.source_payload->new.market_symbol->>'baseAssetSlug'
          or exists (
            select 1 from (values ('avalanche','avalanche-2','AVAX'),
      ('binance-coin','binancecoin','BNB'),
      ('near-protocol','near','NEAR'),
      ('pe-pe','pepe','PEPE'),
      ('pol','polygon-ecosystem-token','POL'),
      ('shiba','shiba-inu','SHIB')) as slug_alias(source_slug,coingecko_id,base_symbol)
            where slug_alias.source_slug=new.source_payload->new.market_symbol->>'baseAssetSlug'
              and slug_alias.coingecko_id=new.coingecko_id
              and slug_alias.base_symbol=upper(new.base_symbol)
          )
        )
      )
    )
    and not exists(select 1 from public.admin_market_listings l join public.crypto_assets c2 using(coingecko_id) where upper(c2.symbol)=upper(ca.symbol) and l.coingecko_id<>ca.coingecko_id)
    and not exists(select 1 from public.demo_trading_pairs dp where dp.pair_symbol=upper(ca.symbol)||'USDT' and dp.base_coingecko_id<>ca.coingecko_id)
  on conflict(coingecko_id) do nothing;
 end if;
 return new;
end;
$function$


 )
 insert into public.exchange_asset_observations(exchange,market_symbol,base_symbol,quote_symbol,asset_name,source_url,source_payload,is_active,last_seen_at)
 select d.exchange,d.market_symbol,d.base_symbol,d.quote_symbol,d.asset_name,d.source_url,d.source_payload,d.is_active,now()
 from (
  select distinct on (exchange,market_symbol) exchange,market_symbol,base_symbol,quote_symbol,asset_name,source_url,source_payload,is_active
  from rows where market_symbol is not null and base_symbol is not null
  order by exchange,market_symbol,(asset_name is not null) desc
 ) d
 on conflict(exchange,market_symbol) do update set base_symbol=excluded.base_symbol,quote_symbol=excluded.quote_symbol,
 asset_name=coalesce(excluded.asset_name,public.exchange_asset_observations.asset_name),source_payload=excluded.source_payload,is_active=excluded.is_active,last_seen_at=now()
 WHERE public.exchange_asset_observations.base_symbol IS DISTINCT FROM EXCLUDED.base_symbol
    OR public.exchange_asset_observations.quote_symbol IS DISTINCT FROM EXCLUDED.quote_symbol
    OR public.exchange_asset_observations.asset_name IS DISTINCT FROM COALESCE(EXCLUDED.asset_name,public.exchange_asset_observations.asset_name)
    OR public.exchange_asset_observations.source_payload IS DISTINCT FROM EXCLUDED.source_payload
    OR public.exchange_asset_observations.is_active IS DISTINCT FROM EXCLUDED.is_active
    OR public.exchange_asset_observations.last_seen_at IS NULL
    OR public.exchange_asset_observations.last_seen_at < now() - interval '30 minutes';
 get diagnostics v_ingested=row_count;
 -- Kifpool headerCoins is a coin catalog, not a market feed. Quarantine
 -- historical synthetic symbol/IRT observations before the matcher runs.
 -- Keep source_payload for audit; do not delete curated listings or demo pairs.
 update public.exchange_asset_observations o
 set is_active=false,coingecko_id=null,match_status='pending'
 where o.exchange='kifpool'
   and o.is_active is true
   and o.market_symbol=o.base_symbol
   and o.quote_symbol='IRT'
   and o.source_payload ? 'nameId';
 update public.exchange_asset_sync_requests q set processed_at=now(),http_status=r.status_code,error_message=case when r.status_code=200 and private.try_parse_jsonb(r.content) is null then 'Invalid JSON response; skipped safely and will retry on next scheduled sync' else left(r.error_msg,500) end
 from net._http_response r where r.id=q.request_id and q.processed_at is null;
 get diagnostics v_processed=row_count;
 with arzinja_exact as (
  select o.id,ca.coingecko_id
  from public.exchange_asset_observations o
  join public.crypto_assets ca
    on ca.is_active is true
   and upper(ca.symbol)=upper(o.base_symbol)
   and (
     ca.coingecko_id=o.source_payload->o.market_symbol->>'baseAssetSlug'
     or exists (
       select 1 from (values ('avalanche','avalanche-2','AVAX'),
      ('binance-coin','binancecoin','BNB'),
      ('near-protocol','near','NEAR'),
      ('pe-pe','pepe','PEPE'),
      ('pol','polygon-ecosystem-token','POL'),
      ('shiba','shiba-inu','SHIB')) as slug_alias(source_slug,coingecko_id,base_symbol)
       where slug_alias.source_slug=o.source_payload->o.market_symbol->>'baseAssetSlug'
         and slug_alias.coingecko_id=ca.coingecko_id
         and slug_alias.base_symbol=upper(o.base_symbol)
     )
   )
  where o.exchange='arzinja' and o.is_active is true
 ), kifpool_exact as (
  select o.id,ca.coingecko_id
  from public.exchange_asset_observations o join public.crypto_assets ca
   on ca.is_active is true
   and (
    upper(ca.symbol)=upper(o.base_symbol)
    or (o.exchange='kifpool' and o.base_symbol='ETNM' and ca.coingecko_id='electroneum')
    or (o.exchange='kifpool' and o.base_symbol='GNS' and ca.coingecko_id='gains-network')
   )
   and (
    (
     ca.coingecko_id=o.source_payload->>'nameId'
     and (
      regexp_replace(lower(o.asset_name),'[^a-z0-9]','','g')=regexp_replace(lower(ca.name),'[^a-z0-9]','','g')
      or exists (
       select 1
       from (values
        ('adex','adex','heyaura'),
        ('crypto-com-chain','cryptocomcoin','cronos'),
        ('elrond-erd-2','elrond','multiversx'),
        ('blockstack','blockstack','stacks'),
        ('the-open-network','gram','gramprevtoncoin'),
        ('frax','frax','legacyfraxdollar'),
        ('kishu-inu','kishu','kishuinu'),
        ('centrifuge','centrifuge','centrifugeold'),
        ('jupiter','jupiter','jupiterproject'),
        ('apriori','apriori','capricorn'),
        ('avantis','avantis','veranta'),
        ('assemble-protocol','assembleprotocol','assembleai'),
        ('certik','certik','shentu'),
        ('everdome','everdome','humainweb3'),
        ('ankr','ankr','ankrnetwork'),
        ('band-protocol','bandprotocol','band'),
        ('binancecoin','binancecoin','bnb'),
        ('superfarm','superfarm','superverse'),
        ('busy-dao','busydao','busy'),
        ('dtec-token','dtec','dtectoken'),
        ('dusk-network','dusknetwork','dusk'),
        ('farcana','farcana','farlabs'),
        ('ftx-token','ftxtoken','ftx'),
        ('gme','gmeonsol','gme'),
        ('gamee','gmee','gamee'),
        ('stepn','stepn','gmt'),
        ('mx-token','mxtoken','mx'),
        ('nodecoin','nodecoin','nodepay'),
        ('near','near','nearprotocol'),
        ('apenft','apenft','ainft'),
        ('noot-noot','noot','nootnoot'),
        ('origin-protocol','originprotocol','origintoken'),
        ('ondo-finance','ondofinance','ondo'),
        ('subsquid','subsquid','sqd'),
        ('tokocrypto','tokotoken','tokocrypto'),
        ('usd-coin','usdcoin','usdc'),
        ('vapor-wallet','vaporwallet','vaporfund'),
        ('zignaly','zignaly','zigfinance'),
        ('0x','0x','0xprotocol')
       ) as aliases(coingecko_id,legacy_name,current_name)
       where aliases.coingecko_id=ca.coingecko_id
        and aliases.legacy_name=regexp_replace(lower(o.asset_name),'[^a-z0-9]','','g')
        and aliases.current_name=regexp_replace(lower(ca.name),'[^a-z0-9]','','g')
      )
     )
    )
    or exists (
     select 1
     from (values
      ('arpa-chain','arpa','arpachain','arpa')
     ) as legacy_ids(source_id,coingecko_id,legacy_name,current_name)
     where legacy_ids.source_id=o.source_payload->>'nameId'
      and legacy_ids.coingecko_id=ca.coingecko_id
      and legacy_ids.legacy_name=regexp_replace(lower(o.asset_name),'[^a-z0-9]','','g')
      and legacy_ids.current_name=regexp_replace(lower(ca.name),'[^a-z0-9]','','g')
    )
    or (
      o.exchange='kifpool'
      and o.base_symbol='GNS'
      and ca.coingecko_id='gains-network'
      and regexp_replace(lower(o.asset_name),'[^a-z0-9]','','g')='gainsnetwork'
      and regexp_replace(lower(ca.name),'[^a-z0-9]','','g')='gains'
    )
   )
  where o.exchange='kifpool' and o.is_active is true and o.asset_name is not null and nullif(o.source_payload->>'nameId','') is not null
 ), ordinary_candidates as (
  select o.id,ca.coingecko_id,count(ca.coingecko_id) over(partition by o.id) candidate_count
  from public.exchange_asset_observations o join public.crypto_assets ca on ca.is_active is true
   and (upper(ca.symbol)=upper(o.base_symbol) or (o.exchange='abantether' and o.base_symbol='GNS' and ca.coingecko_id='gains-network'))
  where o.is_active is true and o.asset_name is not null
   and not (o.exchange='arzinja' and exists(select 1 from arzinja_exact ax where ax.id=o.id))
   and (o.exchange<>'kifpool' or not exists(select 1 from kifpool_exact k where k.id=o.id))
   and (
    (
     o.exchange='kifpool'
     and exists (
      select 1 from public.crypto_assets exact_ca
      where upper(exact_ca.symbol)=upper(o.base_symbol) and exact_ca.is_active is true
       and regexp_replace(lower(o.asset_name),'[^a-z0-9]','','g')=regexp_replace(lower(exact_ca.name),'[^a-z0-9]','','g')
     )
     and regexp_replace(lower(o.asset_name),'[^a-z0-9]','','g')=regexp_replace(lower(ca.name),'[^a-z0-9]','','g')
    )
    or (
     not (
      o.exchange='kifpool'
      and exists (
       select 1 from public.crypto_assets exact_ca
       where upper(exact_ca.symbol)=upper(o.base_symbol) and exact_ca.is_active is true
        and regexp_replace(lower(o.asset_name),'[^a-z0-9]','','g')=regexp_replace(lower(exact_ca.name),'[^a-z0-9]','','g')
      )
     )
     and (
      regexp_replace(lower(o.asset_name),'[^a-z0-9]','','g')=regexp_replace(lower(ca.name),'[^a-z0-9]','','g')
      or (length(regexp_replace(lower(o.asset_name),'[^a-z0-9]','','g'))>=5 and length(regexp_replace(lower(ca.name),'[^a-z0-9]','','g'))>=5
       and (regexp_replace(lower(o.asset_name),'[^a-z0-9]','','g') like '%'||regexp_replace(lower(ca.name),'[^a-z0-9]','','g')||'%'
        or regexp_replace(lower(ca.name),'[^a-z0-9]','','g') like '%'||regexp_replace(lower(o.asset_name),'[^a-z0-9]','','g')||'%'))
     )
    )
   )
 ), all_candidates as (
  select id,coingecko_id,1::bigint candidate_count from arzinja_exact
  union all select id,coingecko_id,1::bigint candidate_count from kifpool_exact
  union all select id,coingecko_id,candidate_count from ordinary_candidates
 ), chosen as (
  select id,min(coingecko_id) filter(where candidate_count=1) coingecko_id,max(candidate_count) candidate_count
  from all_candidates group by id
 )
 update public.exchange_asset_observations o set coingecko_id=c.coingecko_id,
  match_status=case when c.candidate_count=1 then 'matched' when c.candidate_count>1 then 'ambiguous' else 'pending' end
 from chosen c where o.id=c.id
  and (
    o.coingecko_id IS DISTINCT FROM c.coingecko_id
    OR o.match_status IS DISTINCT FROM CASE
      WHEN c.candidate_count=1 THEN 'matched'
      WHEN c.candidate_count>1 THEN 'ambiguous'
      ELSE 'pending'
    END
  );
 update public.exchange_asset_observations o set coingecko_id=null,match_status='unmatched'
 where o.is_active is true and o.asset_name is not null
  and not exists(select 1 from public.crypto_assets ca where upper(ca.symbol)=upper(o.base_symbol) and ca.is_active is true)
  and not (o.exchange='kifpool' and exists(
   select 1 from public.crypto_assets ca
   where ca.coingecko_id=o.source_payload->>'nameId' and ca.is_active is true
    and regexp_replace(lower(o.asset_name),'[^a-z0-9]','','g')=regexp_replace(lower(ca.name),'[^a-z0-9]','','g')
  ))
  and not (
   o.exchange='arzinja' and exists (
    select 1 from public.crypto_assets ca
    where ca.is_active is true and upper(ca.symbol)=upper(o.base_symbol)
     and (
      ca.coingecko_id=o.source_payload->o.market_symbol->>'baseAssetSlug'
      or exists (
       select 1 from (values ('avalanche','avalanche-2','AVAX'),
      ('binance-coin','binancecoin','BNB'),
      ('near-protocol','near','NEAR'),
      ('pe-pe','pepe','PEPE'),
      ('pol','polygon-ecosystem-token','POL'),
      ('shiba','shiba-inu','SHIB')) as slug_alias(source_slug,coingecko_id,base_symbol)
       where slug_alias.source_slug=o.source_payload->o.market_symbol->>'baseAssetSlug'
        and slug_alias.coingecko_id=ca.coingecko_id
        and slug_alias.base_symbol=upper(o.base_symbol)
      )
     )
   )
  )
  and not (
   o.exchange in ('abantether','kifpool') and o.base_symbol='GNS'
   and exists (
    select 1 from public.crypto_assets ca
    where ca.coingecko_id='gains-network' and ca.is_active is true
     and regexp_replace(lower(o.asset_name),'[^a-z0-9]','','g')='gainsnetwork'
     and regexp_replace(lower(ca.name),'[^a-z0-9]','','g')='gains'
   )
  )
  and (o.coingecko_id IS NOT NULL OR o.match_status IS DISTINCT FROM 'unmatched');
 return jsonb_build_object('processed_requests',v_processed,'upserted_rows',v_ingested);
end;
$function$;

-- Keep the duplicate-ticker guard except for this evidence-backed legacy GNS alias.
-- The existing curated-listing uniqueness trigger still prevents a second GAINS listing,
-- and the demo-pair collision guard remains unchanged.
CREATE OR REPLACE FUNCTION private.auto_list_verified_exchange_asset()
 RETURNS trigger
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
begin
 if new.exchange <> 'kifpool'
    and new.match_status='matched'
    and new.is_active is true
    and new.coingecko_id is not null
    and (
      tg_op='INSERT'
      or old.match_status is distinct from new.match_status
      or old.coingecko_id is distinct from new.coingecko_id
      or old.is_active is distinct from new.is_active
    )
 then
  insert into public.admin_market_listings(coingecko_id,added_by)
  select ca.coingecko_id,null::uuid from public.crypto_assets ca
  where ca.coingecko_id=new.coingecko_id and ca.is_active is true
    and ca.current_price_usd>0 and ca.last_updated>=now()-interval '24 hours'
    and (
      (select count(*) from public.crypto_assets c2 where c2.is_active is true and upper(c2.symbol)=upper(ca.symbol))=1
      or (
        new.exchange in ('abantether','kifpool')
        and new.base_symbol='GNS'
        and new.coingecko_id='gains-network'
        and regexp_replace(lower(new.asset_name),'[^a-z0-9]','','g')='gainsnetwork'
      )
      or (
        new.exchange='arzinja'
        and (
          new.coingecko_id=new.source_payload->new.market_symbol->>'baseAssetSlug'
          or exists (
            select 1 from (values ('avalanche','avalanche-2','AVAX'),
      ('binance-coin','binancecoin','BNB'),
      ('near-protocol','near','NEAR'),
      ('pe-pe','pepe','PEPE'),
      ('pol','polygon-ecosystem-token','POL'),
      ('shiba','shiba-inu','SHIB')) as slug_alias(source_slug,coingecko_id,base_symbol)
            where slug_alias.source_slug=new.source_payload->new.market_symbol->>'baseAssetSlug'
              and slug_alias.coingecko_id=new.coingecko_id
              and slug_alias.base_symbol=upper(new.base_symbol)
          )
        )
      )
    )
    and not exists(select 1 from public.admin_market_listings l join public.crypto_assets c2 using(coingecko_id) where upper(c2.symbol)=upper(ca.symbol) and l.coingecko_id<>ca.coingecko_id)
    and not exists(select 1 from public.demo_trading_pairs dp where dp.pair_symbol=upper(ca.symbol)||'USDT' and dp.base_coingecko_id<>ca.coingecko_id)
  on conflict(coingecko_id) do nothing;
 end if;
 return new;
end;
$function$;

 insert into public.exchange_asset_observations(exchange,market_symbol,base_symbol,quote_symbol,asset_name,source_url,source_payload,is_active,last_seen_at)
 select d.exchange,d.market_symbol,d.base_symbol,d.quote_symbol,d.asset_name,d.source_url,d.source_payload,d.is_active,now()
 from (
  select distinct on (exchange,market_symbol) exchange,market_symbol,base_symbol,quote_symbol,asset_name,source_url,source_payload,is_active
  from rows where market_symbol is not null and base_symbol is not null
  order by exchange,market_symbol,(asset_name is not null) desc
 ) d
 on conflict(exchange,market_symbol) do update set base_symbol=excluded.base_symbol,quote_symbol=excluded.quote_symbol,
 asset_name=coalesce(excluded.asset_name,public.exchange_asset_observations.asset_name),source_payload=excluded.source_payload,is_active=excluded.is_active,last_seen_at=now()
 WHERE public.exchange_asset_observations.base_symbol IS DISTINCT FROM EXCLUDED.base_symbol
    OR public.exchange_asset_observations.quote_symbol IS DISTINCT FROM EXCLUDED.quote_symbol
    OR public.exchange_asset_observations.asset_name IS DISTINCT FROM COALESCE(EXCLUDED.asset_name,public.exchange_asset_observations.asset_name)
    OR public.exchange_asset_observations.source_payload IS DISTINCT FROM EXCLUDED.source_payload
    OR public.exchange_asset_observations.is_active IS DISTINCT FROM EXCLUDED.is_active
    OR public.exchange_asset_observations.last_seen_at IS NULL
    OR public.exchange_asset_observations.last_seen_at < now() - interval '30 minutes';
 get diagnostics v_ingested=row_count;
 -- Kifpool headerCoins is a coin catalog, not a market feed. Quarantine
 -- historical synthetic symbol/IRT observations before the matcher runs.
 -- Keep source_payload for audit; do not delete curated listings or demo pairs.
 update public.exchange_asset_observations o
 set is_active=false,coingecko_id=null,match_status='pending'
 where o.exchange='kifpool'
   and o.is_active is true
   and o.market_symbol=o.base_symbol
   and o.quote_symbol='IRT'
   and o.source_payload ? 'nameId';
 update public.exchange_asset_sync_requests q set processed_at=now(),http_status=r.status_code,error_message=case when r.status_code=200 and private.try_parse_jsonb(r.content) is null then 'Invalid JSON response; skipped safely and will retry on next scheduled sync' else left(r.error_msg,500) end
 from net._http_response r where r.id=q.request_id and q.processed_at is null;
 get diagnostics v_processed=row_count;
 with arzinja_exact as (
  select o.id,ca.coingecko_id
  from public.exchange_asset_observations o
  join public.crypto_assets ca
    on ca.is_active is true
   and upper(ca.symbol)=upper(o.base_symbol)
   and (
     ca.coingecko_id=o.source_payload->o.market_symbol->>'baseAssetSlug'
     or exists (
       select 1 from (values ('avalanche','avalanche-2','AVAX'),
      ('binance-coin','binancecoin','BNB'),
      ('near-protocol','near','NEAR'),
      ('pe-pe','pepe','PEPE'),
      ('pol','polygon-ecosystem-token','POL'),
      ('shiba','shiba-inu','SHIB')) as slug_alias(source_slug,coingecko_id,base_symbol)
       where slug_alias.source_slug=o.source_payload->o.market_symbol->>'baseAssetSlug'
         and slug_alias.coingecko_id=ca.coingecko_id
         and slug_alias.base_symbol=upper(o.base_symbol)
     )
   )
  where o.exchange='arzinja' and o.is_active is true
 ), kifpool_exact as (
  select o.id,ca.coingecko_id
  from public.exchange_asset_observations o join public.crypto_assets ca
   on ca.is_active is true
   and (
    upper(ca.symbol)=upper(o.base_symbol)
    or (o.exchange='kifpool' and o.base_symbol='ETNM' and ca.coingecko_id='electroneum')
    or (o.exchange='kifpool' and o.base_symbol='GNS' and ca.coingecko_id='gains-network')
   )
   and (
    (
     ca.coingecko_id=o.source_payload->>'nameId'
     and (
      regexp_replace(lower(o.asset_name),'[^a-z0-9]','','g')=regexp_replace(lower(ca.name),'[^a-z0-9]','','g')
      or exists (
       select 1
       from (values
        ('adex','adex','heyaura'),
        ('crypto-com-chain','cryptocomcoin','cronos'),
        ('elrond-erd-2','elrond','multiversx'),
        ('blockstack','blockstack','stacks'),
        ('the-open-network','gram','gramprevtoncoin'),
        ('frax','frax','legacyfraxdollar'),
        ('kishu-inu','kishu','kishuinu'),
        ('centrifuge','centrifuge','centrifugeold'),
        ('jupiter','jupiter','jupiterproject'),
        ('apriori','apriori','capricorn'),
        ('avantis','avantis','veranta'),
        ('assemble-protocol','assembleprotocol','assembleai'),
        ('certik','certik','shentu'),
        ('everdome','everdome','humainweb3'),
        ('ankr','ankr','ankrnetwork'),
        ('band-protocol','bandprotocol','band'),
        ('binancecoin','binancecoin','bnb'),
        ('superfarm','superfarm','superverse'),
        ('busy-dao','busydao','busy'),
        ('dtec-token','dtec','dtectoken'),
        ('dusk-network','dusknetwork','dusk'),
        ('farcana','farcana','farlabs'),
        ('ftx-token','ftxtoken','ftx'),
        ('gme','gmeonsol','gme'),
        ('gamee','gmee','gamee'),
        ('stepn','stepn','gmt'),
        ('mx-token','mxtoken','mx'),
        ('nodecoin','nodecoin','nodepay'),
        ('near','near','nearprotocol'),
        ('apenft','apenft','ainft'),
        ('noot-noot','noot','nootnoot'),
        ('origin-protocol','originprotocol','origintoken'),
        ('ondo-finance','ondofinance','ondo'),
        ('subsquid','subsquid','sqd'),
        ('tokocrypto','tokotoken','tokocrypto'),
        ('usd-coin','usdcoin','usdc'),
        ('vapor-wallet','vaporwallet','vaporfund'),
        ('zignaly','zignaly','zigfinance'),
        (chr(48)||chr(120),chr(48)||chr(120),chr(48)||chr(120)||'protocol')
       ) as aliases(coingecko_id,legacy_name,current_name)
       where aliases.coingecko_id=ca.coingecko_id
        and aliases.legacy_name=regexp_replace(lower(o.asset_name),'[^a-z0-9]','','g')
        and aliases.current_name=regexp_replace(lower(ca.name),'[^a-z0-9]','','g')
      )
     )
    )
    or exists (
     select 1
     from (values
      ('arpa-chain','arpa','arpachain','arpa')
     ) as legacy_ids(source_id,coingecko_id,legacy_name,current_name)
     where legacy_ids.source_id=o.source_payload->>'nameId'
      and legacy_ids.coingecko_id=ca.coingecko_id
      and legacy_ids.legacy_name=regexp_replace(lower(o.asset_name),'[^a-z0-9]','','g')
      and legacy_ids.current_name=regexp_replace(lower(ca.name),'[^a-z0-9]','','g')
    )
    or (
      o.exchange='kifpool'
      and o.base_symbol='GNS'
      and ca.coingecko_id='gains-network'
      and regexp_replace(lower(o.asset_name),'[^a-z0-9]','','g')='gainsnetwork'
      and regexp_replace(lower(ca.name),'[^a-z0-9]','','g')='gains'
    )
   )
  where o.exchange='kifpool' and o.is_active is true and o.asset_name is not null and nullif(o.source_payload->>'nameId','') is not null
 ), ordinary_candidates as (
  select o.id,ca.coingecko_id,count(ca.coingecko_id) over(partition by o.id) candidate_count
  from public.exchange_asset_observations o join public.crypto_assets ca on ca.is_active is true
   and (upper(ca.symbol)=upper(o.base_symbol) or (o.exchange='abantether' and o.base_symbol='GNS' and ca.coingecko_id='gains-network'))
  where o.is_active is true and o.asset_name is not null
   and not (o.exchange='arzinja' and exists(select 1 from arzinja_exact ax where ax.id=o.id))
   and (o.exchange<>'kifpool' or not exists(select 1 from kifpool_exact k where k.id=o.id))
   and (
    (
     o.exchange='kifpool'
     and exists (
      select 1 from public.crypto_assets exact_ca
      where upper(exact_ca.symbol)=upper(o.base_symbol) and exact_ca.is_active is true
       and regexp_replace(lower(o.asset_name),'[^a-z0-9]','','g')=regexp_replace(lower(exact_ca.name),'[^a-z0-9]','','g')
     )
     and regexp_replace(lower(o.asset_name),'[^a-z0-9]','','g')=regexp_replace(lower(ca.name),'[^a-z0-9]','','g')
    )
    or (
     not (
      o.exchange='kifpool'
      and exists (
       select 1 from public.crypto_assets exact_ca
       where upper(exact_ca.symbol)=upper(o.base_symbol) and exact_ca.is_active is true
        and regexp_replace(lower(o.asset_name),'[^a-z0-9]','','g')=regexp_replace(lower(exact_ca.name),'[^a-z0-9]','','g')
      )
     )
     and (
      regexp_replace(lower(o.asset_name),'[^a-z0-9]','','g')=regexp_replace(lower(ca.name),'[^a-z0-9]','','g')
      or (length(regexp_replace(lower(o.asset_name),'[^a-z0-9]','','g'))>=5 and length(regexp_replace(lower(ca.name),'[^a-z0-9]','','g'))>=5
       and (regexp_replace(lower(o.asset_name),'[^a-z0-9]','','g') like '%'||regexp_replace(lower(ca.name),'[^a-z0-9]','','g')||'%'
        or regexp_replace(lower(ca.name),'[^a-z0-9]','','g') like '%'||regexp_replace(lower(o.asset_name),'[^a-z0-9]','','g')||'%'))
     )
    )
   )
 ), all_candidates as (
  select id,coingecko_id,1::bigint candidate_count from arzinja_exact
  union all select id,coingecko_id,1::bigint candidate_count from kifpool_exact
  union all select id,coingecko_id,candidate_count from ordinary_candidates
 ), chosen as (
  select id,min(coingecko_id) filter(where candidate_count=1) coingecko_id,max(candidate_count) candidate_count
  from all_candidates group by id
 )
 update public.exchange_asset_observations o set coingecko_id=c.coingecko_id,
  match_status=case when c.candidate_count=1 then 'matched' when c.candidate_count>1 then 'ambiguous' else 'pending' end
 from chosen c where o.id=c.id
  and (
    o.coingecko_id IS DISTINCT FROM c.coingecko_id
    OR o.match_status IS DISTINCT FROM CASE
      WHEN c.candidate_count=1 THEN 'matched'
      WHEN c.candidate_count>1 THEN 'ambiguous'
      ELSE 'pending'
    END
  );
 update public.exchange_asset_observations o set coingecko_id=null,match_status='unmatched'
 where o.is_active is true and o.asset_name is not null
  and not exists(select 1 from public.crypto_assets ca where upper(ca.symbol)=upper(o.base_symbol) and ca.is_active is true)
  and not (o.exchange='kifpool' and exists(
   select 1 from public.crypto_assets ca
   where ca.coingecko_id=o.source_payload->>'nameId' and ca.is_active is true
    and regexp_replace(lower(o.asset_name),'[^a-z0-9]','','g')=regexp_replace(lower(ca.name),'[^a-z0-9]','','g')
  ))
  and not (
   o.exchange='arzinja' and exists (
    select 1 from public.crypto_assets ca
    where ca.is_active is true and upper(ca.symbol)=upper(o.base_symbol)
     and (
      ca.coingecko_id=o.source_payload->o.market_symbol->>'baseAssetSlug'
      or exists (
       select 1 from (values ('avalanche','avalanche-2','AVAX'),
      ('binance-coin','binancecoin','BNB'),
      ('near-protocol','near','NEAR'),
      ('pe-pe','pepe','PEPE'),
      ('pol','polygon-ecosystem-token','POL'),
      ('shiba','shiba-inu','SHIB')) as slug_alias(source_slug,coingecko_id,base_symbol)
       where slug_alias.source_slug=o.source_payload->o.market_symbol->>'baseAssetSlug'
        and slug_alias.coingecko_id=ca.coingecko_id
        and slug_alias.base_symbol=upper(o.base_symbol)
      )
     )
   )
  )
  and not (
   o.exchange in ('abantether','kifpool') and o.base_symbol='GNS'
   and exists (
    select 1 from public.crypto_assets ca
    where ca.coingecko_id='gains-network' and ca.is_active is true
     and regexp_replace(lower(o.asset_name),'[^a-z0-9]','','g')='gainsnetwork'
     and regexp_replace(lower(ca.name),'[^a-z0-9]','','g')='gains'
   )
  )
  and (o.coingecko_id IS NOT NULL OR o.match_status IS DISTINCT FROM 'unmatched');
 return jsonb_build_object('processed_requests',v_processed,'upserted_rows',v_ingested);
end;
$function$;

-- Keep the duplicate-ticker guard except for this evidence-backed legacy GNS alias.
-- The existing curated-listing uniqueness trigger still prevents a second GAINS listing,
-- and the demo-pair collision guard remains unchanged.
CREATE OR REPLACE FUNCTION private.auto_list_verified_exchange_asset()
 RETURNS trigger
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
begin
 if new.match_status='matched'
    and new.is_active is true
    and new.coingecko_id is not null
    and (
      tg_op='INSERT'
      or old.match_status is distinct from new.match_status
      or old.coingecko_id is distinct from new.coingecko_id
      or old.is_active is distinct from new.is_active
    )
 then
  insert into public.admin_market_listings(coingecko_id,added_by)
  select ca.coingecko_id,null::uuid from public.crypto_assets ca
  where ca.coingecko_id=new.coingecko_id and ca.is_active is true
    and ca.current_price_usd>0 and ca.last_updated>=now()-interval '24 hours'
    and (
      (select count(*) from public.crypto_assets c2 where c2.is_active is true and upper(c2.symbol)=upper(ca.symbol))=1
      or (
        new.exchange in ('abantether','kifpool')
        and new.base_symbol='GNS'
        and new.coingecko_id='gains-network'
        and regexp_replace(lower(new.asset_name),'[^a-z0-9]','','g')='gainsnetwork'
      )
      or (
        new.exchange='arzinja'
        and (
          new.coingecko_id=new.source_payload->new.market_symbol->>'baseAssetSlug'
          or exists (
            select 1 from (values ('avalanche','avalanche-2','AVAX'),
      ('binance-coin','binancecoin','BNB'),
      ('near-protocol','near','NEAR'),
      ('pe-pe','pepe','PEPE'),
      ('pol','polygon-ecosystem-token','POL'),
      ('shiba','shiba-inu','SHIB')) as slug_alias(source_slug,coingecko_id,base_symbol)
            where slug_alias.source_slug=new.source_payload->new.market_symbol->>'baseAssetSlug'
              and slug_alias.coingecko_id=new.coingecko_id
              and slug_alias.base_symbol=upper(new.base_symbol)
          )
        )
      )
    )
    and not exists(select 1 from public.admin_market_listings l join public.crypto_assets c2 using(coingecko_id) where upper(c2.symbol)=upper(ca.symbol) and l.coingecko_id<>ca.coingecko_id)
    and not exists(select 1 from public.demo_trading_pairs dp where dp.pair_symbol=upper(ca.symbol)||'USDT' and dp.base_coingecko_id<>ca.coingecko_id)
  on conflict(coingecko_id) do nothing;
 end if;
 return new;
end;
$function$


 )
 insert into public.exchange_asset_observations(exchange,market_symbol,base_symbol,quote_symbol,asset_name,source_url,source_payload,is_active,last_seen_at)
 select d.exchange,d.market_symbol,d.base_symbol,d.quote_symbol,d.asset_name,d.source_url,d.source_payload,d.is_active,now()
 from (
  select distinct on (exchange,market_symbol) exchange,market_symbol,base_symbol,quote_symbol,asset_name,source_url,source_payload,is_active
  from rows where market_symbol is not null and base_symbol is not null
  order by exchange,market_symbol,(asset_name is not null) desc
 ) d
 on conflict(exchange,market_symbol) do update set base_symbol=excluded.base_symbol,quote_symbol=excluded.quote_symbol,
 asset_name=coalesce(excluded.asset_name,public.exchange_asset_observations.asset_name),source_payload=excluded.source_payload,is_active=excluded.is_active,last_seen_at=now()
 WHERE public.exchange_asset_observations.base_symbol IS DISTINCT FROM EXCLUDED.base_symbol
    OR public.exchange_asset_observations.quote_symbol IS DISTINCT FROM EXCLUDED.quote_symbol
    OR public.exchange_asset_observations.asset_name IS DISTINCT FROM COALESCE(EXCLUDED.asset_name,public.exchange_asset_observations.asset_name)
    OR public.exchange_asset_observations.source_payload IS DISTINCT FROM EXCLUDED.source_payload
    OR public.exchange_asset_observations.is_active IS DISTINCT FROM EXCLUDED.is_active
    OR public.exchange_asset_observations.last_seen_at IS NULL
    OR public.exchange_asset_observations.last_seen_at < now() - interval '30 minutes';
 get diagnostics v_ingested=row_count;
 -- Kifpool headerCoins is a coin catalog, not a market feed. Quarantine
 -- historical synthetic symbol/IRT observations before the matcher runs.
 -- Keep source_payload for audit; do not delete curated listings or demo pairs.
 update public.exchange_asset_observations o
 set is_active=false,coingecko_id=null,match_status='pending'
 where o.exchange='kifpool'
   and o.is_active is true
   and o.market_symbol=o.base_symbol
   and o.quote_symbol='IRT'
   and o.source_payload ? 'nameId';
 update public.exchange_asset_sync_requests q set processed_at=now(),http_status=r.status_code,error_message=case when r.status_code=200 and private.try_parse_jsonb(r.content) is null then 'Invalid JSON response; skipped safely and will retry on next scheduled sync' else left(r.error_msg,500) end
 from net._http_response r where r.id=q.request_id and q.processed_at is null;
 get diagnostics v_processed=row_count;
 with arzinja_exact as (
  select o.id,ca.coingecko_id
  from public.exchange_asset_observations o
  join public.crypto_assets ca
    on ca.is_active is true
   and upper(ca.symbol)=upper(o.base_symbol)
   and (
     ca.coingecko_id=o.source_payload->o.market_symbol->>'baseAssetSlug'
     or exists (
       select 1 from (values ('avalanche','avalanche-2','AVAX'),
      ('binance-coin','binancecoin','BNB'),
      ('near-protocol','near','NEAR'),
      ('pe-pe','pepe','PEPE'),
      ('pol','polygon-ecosystem-token','POL'),
      ('shiba','shiba-inu','SHIB')) as slug_alias(source_slug,coingecko_id,base_symbol)
       where slug_alias.source_slug=o.source_payload->o.market_symbol->>'baseAssetSlug'
         and slug_alias.coingecko_id=ca.coingecko_id
         and slug_alias.base_symbol=upper(o.base_symbol)
     )
   )
  where o.exchange='arzinja' and o.is_active is true
 ), kifpool_exact as (
  select o.id,ca.coingecko_id
  from public.exchange_asset_observations o join public.crypto_assets ca
   on ca.is_active is true
   and (
    upper(ca.symbol)=upper(o.base_symbol)
    or (o.exchange='kifpool' and o.base_symbol='ETNM' and ca.coingecko_id='electroneum')
    or (o.exchange='kifpool' and o.base_symbol='GNS' and ca.coingecko_id='gains-network')
   )
   and (
    (
     ca.coingecko_id=o.source_payload->>'nameId'
     and (
      regexp_replace(lower(o.asset_name),'[^a-z0-9]','','g')=regexp_replace(lower(ca.name),'[^a-z0-9]','','g')
      or exists (
       select 1
       from (values
        ('adex','adex','heyaura'),
        ('crypto-com-chain','cryptocomcoin','cronos'),
        ('elrond-erd-2','elrond','multiversx'),
        ('blockstack','blockstack','stacks'),
        ('the-open-network','gram','gramprevtoncoin'),
        ('frax','frax','legacyfraxdollar'),
        ('kishu-inu','kishu','kishuinu'),
        ('centrifuge','centrifuge','centrifugeold'),
        ('jupiter','jupiter','jupiterproject'),
        ('apriori','apriori','capricorn'),
        ('avantis','avantis','veranta'),
        ('assemble-protocol','assembleprotocol','assembleai'),
        ('certik','certik','shentu'),
        ('everdome','everdome','humainweb3'),
        ('ankr','ankr','ankrnetwork'),
        ('band-protocol','bandprotocol','band'),
        ('binancecoin','binancecoin','bnb'),
        ('superfarm','superfarm','superverse'),
        ('busy-dao','busydao','busy'),
        ('dtec-token','dtec','dtectoken'),
        ('dusk-network','dusknetwork','dusk'),
        ('farcana','farcana','farlabs'),
        ('ftx-token','ftxtoken','ftx'),
        ('gme','gmeonsol','gme'),
        ('gamee','gmee','gamee'),
        ('stepn','stepn','gmt'),
        ('mx-token','mxtoken','mx'),
        ('nodecoin','nodecoin','nodepay'),
        ('near','near','nearprotocol'),
        ('apenft','apenft','ainft'),
        ('noot-noot','noot','nootnoot'),
        ('origin-protocol','originprotocol','origintoken'),
        ('ondo-finance','ondofinance','ondo'),
        ('subsquid','subsquid','sqd'),
        ('tokocrypto','tokotoken','tokocrypto'),
        ('usd-coin','usdcoin','usdc'),
        ('vapor-wallet','vaporwallet','vaporfund'),
        ('zignaly','zignaly','zigfinance'),
        ('0x','0x','0xprotocol')
       ) as aliases(coingecko_id,legacy_name,current_name)
       where aliases.coingecko_id=ca.coingecko_id
        and aliases.legacy_name=regexp_replace(lower(o.asset_name),'[^a-z0-9]','','g')
        and aliases.current_name=regexp_replace(lower(ca.name),'[^a-z0-9]','','g')
      )
     )
    )
    or exists (
     select 1
     from (values
      ('arpa-chain','arpa','arpachain','arpa')
     ) as legacy_ids(source_id,coingecko_id,legacy_name,current_name)
     where legacy_ids.source_id=o.source_payload->>'nameId'
      and legacy_ids.coingecko_id=ca.coingecko_id
      and legacy_ids.legacy_name=regexp_replace(lower(o.asset_name),'[^a-z0-9]','','g')
      and legacy_ids.current_name=regexp_replace(lower(ca.name),'[^a-z0-9]','','g')
    )
    or (
      o.exchange='kifpool'
      and o.base_symbol='GNS'
      and ca.coingecko_id='gains-network'
      and regexp_replace(lower(o.asset_name),'[^a-z0-9]','','g')='gainsnetwork'
      and regexp_replace(lower(ca.name),'[^a-z0-9]','','g')='gains'
    )
   )
  where o.exchange='kifpool' and o.is_active is true and o.asset_name is not null and nullif(o.source_payload->>'nameId','') is not null
 ), ordinary_candidates as (
  select o.id,ca.coingecko_id,count(ca.coingecko_id) over(partition by o.id) candidate_count
  from public.exchange_asset_observations o join public.crypto_assets ca on ca.is_active is true
   and (upper(ca.symbol)=upper(o.base_symbol) or (o.exchange='abantether' and o.base_symbol='GNS' and ca.coingecko_id='gains-network'))
  where o.is_active is true and o.asset_name is not null
   and not (o.exchange='arzinja' and exists(select 1 from arzinja_exact ax where ax.id=o.id))
   and (o.exchange<>'kifpool' or not exists(select 1 from kifpool_exact k where k.id=o.id))
   and (
    (
     o.exchange='kifpool'
     and exists (
      select 1 from public.crypto_assets exact_ca
      where upper(exact_ca.symbol)=upper(o.base_symbol) and exact_ca.is_active is true
       and regexp_replace(lower(o.asset_name),'[^a-z0-9]','','g')=regexp_replace(lower(exact_ca.name),'[^a-z0-9]','','g')
     )
     and regexp_replace(lower(o.asset_name),'[^a-z0-9]','','g')=regexp_replace(lower(ca.name),'[^a-z0-9]','','g')
    )
    or (
     not (
      o.exchange='kifpool'
      and exists (
       select 1 from public.crypto_assets exact_ca
       where upper(exact_ca.symbol)=upper(o.base_symbol) and exact_ca.is_active is true
        and regexp_replace(lower(o.asset_name),'[^a-z0-9]','','g')=regexp_replace(lower(exact_ca.name),'[^a-z0-9]','','g')
      )
     )
     and (
      regexp_replace(lower(o.asset_name),'[^a-z0-9]','','g')=regexp_replace(lower(ca.name),'[^a-z0-9]','','g')
      or (length(regexp_replace(lower(o.asset_name),'[^a-z0-9]','','g'))>=5 and length(regexp_replace(lower(ca.name),'[^a-z0-9]','','g'))>=5
       and (regexp_replace(lower(o.asset_name),'[^a-z0-9]','','g') like '%'||regexp_replace(lower(ca.name),'[^a-z0-9]','','g')||'%'
        or regexp_replace(lower(ca.name),'[^a-z0-9]','','g') like '%'||regexp_replace(lower(o.asset_name),'[^a-z0-9]','','g')||'%'))
     )
    )
   )
 ), all_candidates as (
  select id,coingecko_id,1::bigint candidate_count from arzinja_exact
  union all select id,coingecko_id,1::bigint candidate_count from kifpool_exact
  union all select id,coingecko_id,candidate_count from ordinary_candidates
 ), chosen as (
  select id,min(coingecko_id) filter(where candidate_count=1) coingecko_id,max(candidate_count) candidate_count
  from all_candidates group by id
 )
 update public.exchange_asset_observations o set coingecko_id=c.coingecko_id,
  match_status=case when c.candidate_count=1 then 'matched' when c.candidate_count>1 then 'ambiguous' else 'pending' end
 from chosen c where o.id=c.id
  and (
    o.coingecko_id IS DISTINCT FROM c.coingecko_id
    OR o.match_status IS DISTINCT FROM CASE
      WHEN c.candidate_count=1 THEN 'matched'
      WHEN c.candidate_count>1 THEN 'ambiguous'
      ELSE 'pending'
    END
  );
 update public.exchange_asset_observations o set coingecko_id=null,match_status='unmatched'
 where o.is_active is true and o.asset_name is not null
  and not exists(select 1 from public.crypto_assets ca where upper(ca.symbol)=upper(o.base_symbol) and ca.is_active is true)
  and not (o.exchange='kifpool' and exists(
   select 1 from public.crypto_assets ca
   where ca.coingecko_id=o.source_payload->>'nameId' and ca.is_active is true
    and regexp_replace(lower(o.asset_name),'[^a-z0-9]','','g')=regexp_replace(lower(ca.name),'[^a-z0-9]','','g')
  ))
  and not (
   o.exchange='arzinja' and exists (
    select 1 from public.crypto_assets ca
    where ca.is_active is true and upper(ca.symbol)=upper(o.base_symbol)
     and (
      ca.coingecko_id=o.source_payload->o.market_symbol->>'baseAssetSlug'
      or exists (
       select 1 from (values ('avalanche','avalanche-2','AVAX'),
      ('binance-coin','binancecoin','BNB'),
      ('near-protocol','near','NEAR'),
      ('pe-pe','pepe','PEPE'),
      ('pol','polygon-ecosystem-token','POL'),
      ('shiba','shiba-inu','SHIB')) as slug_alias(source_slug,coingecko_id,base_symbol)
       where slug_alias.source_slug=o.source_payload->o.market_symbol->>'baseAssetSlug'
        and slug_alias.coingecko_id=ca.coingecko_id
        and slug_alias.base_symbol=upper(o.base_symbol)
      )
     )
   )
  )
  and not (
   o.exchange in ('abantether','kifpool') and o.base_symbol='GNS'
   and exists (
    select 1 from public.crypto_assets ca
    where ca.coingecko_id='gains-network' and ca.is_active is true
     and regexp_replace(lower(o.asset_name),'[^a-z0-9]','','g')='gainsnetwork'
     and regexp_replace(lower(ca.name),'[^a-z0-9]','','g')='gains'
   )
  )
  and (o.coingecko_id IS NOT NULL OR o.match_status IS DISTINCT FROM 'unmatched');
 return jsonb_build_object('processed_requests',v_processed,'upserted_rows',v_ingested);
end;
$function$;

-- Keep the duplicate-ticker guard except for this evidence-backed legacy GNS alias.
-- The existing curated-listing uniqueness trigger still prevents a second GAINS listing,
-- and the demo-pair collision guard remains unchanged.
CREATE OR REPLACE FUNCTION private.auto_list_verified_exchange_asset()
 RETURNS trigger
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
begin
 if new.exchange <> 'kifpool'
    and new.match_status='matched'
    and new.is_active is true
    and new.coingecko_id is not null
    and (
      tg_op='INSERT'
      or old.match_status is distinct from new.match_status
      or old.coingecko_id is distinct from new.coingecko_id
      or old.is_active is distinct from new.is_active
    )
 then
  insert into public.admin_market_listings(coingecko_id,added_by)
  select ca.coingecko_id,null::uuid from public.crypto_assets ca
  where ca.coingecko_id=new.coingecko_id and ca.is_active is true
    and ca.current_price_usd>0 and ca.last_updated>=now()-interval '24 hours'
    and (
      (select count(*) from public.crypto_assets c2 where c2.is_active is true and upper(c2.symbol)=upper(ca.symbol))=1
      or (
        new.exchange in ('abantether','kifpool')
        and new.base_symbol='GNS'
        and new.coingecko_id='gains-network'
        and regexp_replace(lower(new.asset_name),'[^a-z0-9]','','g')='gainsnetwork'
      )
      or (
        new.exchange='arzinja'
        and (
          new.coingecko_id=new.source_payload->new.market_symbol->>'baseAssetSlug'
          or exists (
            select 1 from (values ('avalanche','avalanche-2','AVAX'),
      ('binance-coin','binancecoin','BNB'),
      ('near-protocol','near','NEAR'),
      ('pe-pe','pepe','PEPE'),
      ('pol','polygon-ecosystem-token','POL'),
      ('shiba','shiba-inu','SHIB')) as slug_alias(source_slug,coingecko_id,base_symbol)
            where slug_alias.source_slug=new.source_payload->new.market_symbol->>'baseAssetSlug'
              and slug_alias.coingecko_id=new.coingecko_id
              and slug_alias.base_symbol=upper(new.base_symbol)
          )
        )
      )
    )
    and not exists(select 1 from public.admin_market_listings l join public.crypto_assets c2 using(coingecko_id) where upper(c2.symbol)=upper(ca.symbol) and l.coingecko_id<>ca.coingecko_id)
    and not exists(select 1 from public.demo_trading_pairs dp where dp.pair_symbol=upper(ca.symbol)||'USDT' and dp.base_coingecko_id<>ca.coingecko_id)
  on conflict(coingecko_id) do nothing;
 end if;
 return new;
end;
$function$;
