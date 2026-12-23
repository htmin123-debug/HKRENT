-- 신청 구분 '법인' → '사업자'. 예전 화면을 열어 둔 손님의 신청이 막히지 않게 '법인'도 계속 받음
alter table public.rental_requests drop constraint if exists rental_requests_cust_type_check;
alter table public.rental_requests add constraint rental_requests_cust_type_check
  check (cust_type is null or cust_type = any (array['일반', '학생/독립영화', '사업자', '법인']));
