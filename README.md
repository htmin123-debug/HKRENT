# FILM HK RENTAL 관리자 (단일 HTML · Supabase)

필름에이치케이(HK PROJECT) 렌탈 장비·예약 관리자 화면.
빌드 도구 없이 `index.html` 한 파일과 Supabase로 동작합니다.

- 배포: https://hkrent.vercel.app (GitHub Pages 사본: https://htmin123-debug.github.io/HKRENT/)
- 데이터: Supabase 프로젝트 `bnyjrobeiiqgavhgiimx` — 장비 카탈로그·예약·고객·방문 기록
- 검색 노출 차단: `noindex, nofollow` 메타 태그 + `robots.txt` (`Disallow: /`)

## 파일

| 파일 | 설명 |
| --- | --- |
| `index.html` | 관리자 앱 전체 (UI·로직·스타일 포함, v353) |
| `web-admin.js` | 보조 스크립트 |
| `quote.html` | 옛 견적 장바구니 페이지 (`rental_requests`에 직접 저장) |
| `assets/logo-white.png` | 로고 |
| `sql/*.sql` | Supabase 테이블 생성 스크립트 (`rental_requests`, `site_visits`, 장비 보관) |

## 수정·배포

1. `main` 브랜치에 푸시하면 hkrent.vercel.app과 GitHub Pages에 반영됩니다.
2. 관리자 화면에서 장비·가격을 저장하면 Supabase가 갱신되고, 렌탈 홈페이지(`rent.filmhk.co.kr`)의 공개 목록도 함께 반영됩니다.
3. 이 저장소는 관리자 화면 전용입니다. 손님용 렌탈 사이트는 별도 저장소(`filmhk-site`)에서 관리합니다.

## 주의

- 관리자 화면이므로 주소를 외부에 공유하지 마세요. 검색 노출만 막아 둔 것이지, 링크를 아는 사람에게 로그인 화면 자체는 보입니다. 데이터는 Supabase 관리자 계정 로그인 후에만 열립니다.
- `data/catalog.js` 정적 스냅샷은 Cloudflare 배포본 쪽에 있어 이 저장소에서 관리하지 않습니다.
