-- 개인정보 보관 기간 자동 삭제 (개인정보처리방침과 같은 기준) — 매일 새벽 4시(한국 시각) 실행
-- · 방문 기록: 1년 지난 것
-- · 예약 신청: 예약으로 이어지지 않은 것(booking_id 없음) 중 처리(또는 접수) 후 1년 지난 것
create extension if not exists pg_cron;

create or replace function public.fhk_retention() returns void language sql security definer set search_path = public as $$
  delete from public.site_visits where at < now() - interval '1 year';
  delete from public.rental_requests
   where (booking_id is null or booking_id = '')
     and coalesce(handled_at, created_at) < now() - interval '1 year';
$$;
revoke all on function public.fhk_retention() from public, anon, authenticated;

select cron.unschedule(jobid) from cron.job where jobname = 'fhk-retention';
select cron.schedule('fhk-retention', '0 19 * * *', 'select public.fhk_retention()');
