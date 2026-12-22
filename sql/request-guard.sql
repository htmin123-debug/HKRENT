-- 렌탈 신청 스팸 막기 — 손님(익명)이 새 신청을 넣을 때만 검사. 관리자 · 신청 고치기(rent_update)는 영향 없음
-- 1시간 기준: 같은 번호 3건 · 같은 IP 5건 · 사이트 전체 30건. 걸리면 저장하지 않고 429(너무 잦음) / 422(형식 오류)
-- IP · 번호는 원래 값 대신 변환한 값(해시)만 따로 적고 하루 뒤 지움
create table if not exists public.rent_guard_log (
  at timestamptz not null default now(), ip_hash text, phone_hash text not null
);
create index if not exists rent_guard_log_at on public.rent_guard_log (at);
alter table public.rent_guard_log enable row level security;   -- 정책 없음 = 밖에서 읽기 · 쓰기 불가
revoke all on public.rent_guard_log from anon, authenticated;

create or replace function public.fhk_request_guard() returns trigger
language plpgsql security definer set search_path = public, extensions as $$
declare
  d  text := regexp_replace(coalesce(new.phone, ''), '\D', '', 'g');
  ip text := nullif(current_setting('request.headers', true), '')::jsonb ->> 'cf-connecting-ip';
  ph text; ih text; n_all int; n_ip int; n_ph int;
begin
  if coalesce(auth.role(), '') <> 'anon' then return new; end if;

  if length(d) not between 9 and 15
     or length(btrim(coalesce(new.name, ''))) not between 1 and 60
     or length(coalesce(new.org, '')) > 200 or length(coalesce(new.cust_type, '')) > 40
     or length(coalesce(new.message, '')) > 8000
     or coalesce(jsonb_typeof(new.items), '') <> 'array' then
    raise sqlstate 'PT422' using message = 'invalid_request';
  end if;
  if jsonb_array_length(new.items) not between 1 and 100 or length(new.items::text) > 60000 then
    raise sqlstate 'PT422' using message = 'invalid_request';
  end if;
  new.created_at := now();   -- 날짜를 속여 알림 · 제한을 피하지 못하게

  -- IPv6 는 앞 64비트가 한 회선이라 그 단위로 묶음
  if ip like '%:%' then ip := host(network(set_masklen(ip::inet, 64))); end if;
  ph := encode(digest('fhk-guard:' || d, 'sha256'), 'hex');
  ih := case when ip is null then null else encode(digest('fhk-guard:' || ip, 'sha256'), 'hex') end;

  perform pg_advisory_xact_lock(hashtext('fhk_request_guard'));   -- 동시에 쏟아져도 정확히 셈
  delete from rent_guard_log where at < now() - interval '1 day';
  select count(*), count(*) filter (where ip_hash = ih), count(*) filter (where phone_hash = ph)
    into n_all, n_ip, n_ph from rent_guard_log where at > now() - interval '1 hour';
  if n_ph >= 3 or n_ip >= 5 or n_all >= 30 then
    raise sqlstate 'PT429' using message = 'too_many_requests';
  end if;
  insert into rent_guard_log (ip_hash, phone_hash) values (ih, ph);
  return new;
end $$;
revoke all on function public.fhk_request_guard() from public, anon, authenticated;
drop trigger if exists fhk_request_guard on public.rental_requests;
create trigger fhk_request_guard before insert on public.rental_requests
  for each row execute function public.fhk_request_guard();
