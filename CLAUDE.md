# FILM HK RENTAL 관리자 — Claude 작업 안내

저장소 소개와 배포 방법은 `README.md`에 있어요. 이 문서는 작업 방식만 다룹니다.

## 이 저장소

- 렌탈 장비·예약·고객을 관리하는 관리자 화면입니다. 빌드 도구 없이 `index.html` 한 파일(약 2만 7천 줄)과 Supabase로 동작합니다.
- `main`에 push하면 hkrent.vercel.app과 GitHub Pages에 바로 반영됩니다. 실제로 쓰는 관리자 화면이라, `main`에 push하기 전에는 사람에게 묻습니다.
- 관리자 화면에서 저장한 장비·가격은 Supabase를 거쳐 손님용 렌탈 홈페이지(`rent.filmhk.co.kr`, 저장소 `filmhk-site`)의 공개 목록에도 반영됩니다. 저장·공개 로직을 고치면 홈페이지 쪽 영향도 함께 살펴봐 주세요.

## 고치는 방식

- `index.html`에는 버전별로 덧붙인 `<script>` 블록이 많습니다(`v14ConsolidatedCore` 등). 같은 함수를 뒤 블록이 덮어쓰는 경우가 있으니, 고치기 전에 그 함수가 마지막으로 정의된 곳을 찾아 봅니다.
- 변경할 때마다 `DISPLAY_VERSION`을 한 단계 올리고, 바뀐 코드 옆에 `// vNNN: 무엇을 왜` 주석을 답니다. 커밋 제목은 `vNNN: 바뀐 점`(한국어)으로 씁니다. `README.md` 파일 표의 버전도 같이 맞춥니다.
- Supabase 테이블을 바꿔야 하면 `sql/`에 새 SQL 파일을 추가하고, 사람이 Supabase에서 직접 실행하도록 알려 줍니다. 운영 데이터를 지우거나 덮어쓰는 SQL은 실행 전에 꼭 확인을 받습니다.
- 코드에 있는 Supabase 키는 공개용 publishable 키입니다. service_role 같은 비밀 키는 저장소에 넣지 않습니다.
- 관리자 화면이라 검색 노출을 막아 뒀습니다(`noindex` 메타 태그, `robots.txt`). 이 설정은 그대로 둡니다.

## 막아 둔 것 (`.claude/settings.json`)

- `.env` 같은 비밀 파일 읽기, 강제 push, `rm -rf`는 막혀 있습니다.
- `main`에 push하려 하면 사람에게 먼저 묻습니다.

## 다 됐다고 말하기 전에

- `python3 .claude/hooks/check.py`가 통과해야 합니다. `index.html`과 `quote.html` 안의 모든 스크립트 문법, `web-admin.js` 문법, `DISPLAY_VERSION` 표기를 확인합니다. 작업을 마칠 때 자동으로도 실행됩니다.
- 화면을 바꿨다면 `python3 -m http.server 8000`으로 띄워서 바뀐 화면을 직접 열어 봅니다. 로그인해야 하는 화면은 확인할 수 없다는 점도 함께 알려 주세요.
- 실패한 것이나 확인하지 못한 것이 있으면 그대로 알려 주세요.
