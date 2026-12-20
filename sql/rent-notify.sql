-- 새 렌탈 신청 알림 (v359) — Supabase → SQL Editor 에서 한 번 실행
-- 신청 표에 '알림 보낸 시각'과 '시도 횟수' 칸을 추가. 이미 들어 있는 신청은 '보냄'으로 표시(예전 신청에 알림이 한꺼번에 가는 것 방지).
alter table public.rental_requests add column if not exists notified_at timestamptz;
alter table public.rental_requests add column if not exists notify_try  integer not null default 0;
update public.rental_requests set notified_at = now() where notified_at is null;
create index if not exists rental_requests_notify_idx on public.rental_requests (created_at) where notified_at is null;

-- 손님(익명)이 보낸 신청에 이 칸을 넣지 못하게: 새 신청은 항상 '아직 안 보냄'으로 시작
create or replace function public.rental_requests_notify_reset() returns trigger language plpgsql as $$
begin new.notified_at := null; new.notify_try := 0; return new; end $$;
drop trigger if exists rental_requests_notify_reset on public.rental_requests;
create trigger rental_requests_notify_reset before insert on public.rental_requests for each row execute function public.rental_requests_notify_reset();
