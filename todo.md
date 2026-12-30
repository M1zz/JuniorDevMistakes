# TODO

## App Store 심사 대응
- [x] Paywall에 이용약관(EULA)/개인정보처리방침 링크 추가 (3.1.2(c), c4b06b6)
- [ ] App Store Connect 앱 설명(Description) 하단에 이용약관(EULA) 링크 추가 — 3.1.2(c) 리젝 대응
- [ ] App Review Information의 Notes 필드에 EULA 링크 위치 안내 문구 추가
- [ ] 심사 메시지에 스크린 레코딩 첨부하여 회신

## 리브랜딩 (앱 이름 · 아이콘) — 2026-11-15 진행분

### 결정된 것
- 앱 이름: 한국어 "시니어 개발자로", 영어 "Road to Senior Dev" (영어 홈 화면 이름은 잘림 방지로 "Senior Dev")
- 아이콘: 9차 N3 반창고 붙인 버그 (버그 = 실수, 반창고 = 고쳐 준다). 원본 design/icon-drafts/v9/N3.svg

### 완료
- [x] git pull (원격 47개 커밋 반영)
- [x] InfoPlist.xcstrings 표시 이름 ko · en · en-GB 변경, pbxproj 기본 표시 이름 변경
- [x] APPSTORE.md ko · en · en-GB 이름 · 부제 · 설명 속 앱 이름 변경
- [x] 소개 · 지원 · 개인정보 페이지 ko · en · en-GB 앱 이름 변경 (docs/, docs/site/*.json, scripts/docs_i18n/*.json)
- [x] 빌드 확인 (iOS 시뮬레이터, 에러 없음)
- [x] 아이콘 시안 1~6차 제작 → design/icon-drafts/ (drafts.html 을 브라우저로 열면 전체 비교)
  - 온라인 시안 페이지: https://claude.ai/artifact/DN3i6aPnYkdrKs1YhJHbrY
  - 6차(최신): P1 미드나잇 터미널(추천) · P2 인디고 글로우 · P3 페이퍼 · P4 선라이즈
  - P1~P4.svg 와 1024 PNG 포함, make_icons.py 로 다시 생성 가능 (cd design/icon-drafts && python3 make_icons.py)

- [x] 7차 "쌈뽕 버전" 제작 → design/icon-drafts/v7/ (K1 키캡 · K2 네온 · K3 리퀴드 글래스 · K4 레벨 업, make_v7.py 로 재생성)
- [x] 8차 플랫(그라데이션 없음) 제작 → design/icon-drafts/v8/ (F1 큰 체크 · F2 빨강→초록 · F3 터미널 · F4 잘린 괄호 · F5 체크리스트 · F6 코랄 원, make_v8.py)
- [x] 9차 새 소재(플랫) 제작 → design/icon-drafts/v9/ (N1 고무 오리 · N2 뿔테 안경 · N3 반창고 버그 · N4 경험치 바 · N5 깃 그래프 · N6 픽셀 왕관, make_v9.py)

### 다음에 할 일
- [x] 아이콘 최종안: 9차 N3 반창고 버그
- [x] AppIcon 1024.png 교체 (알파 없는 RGB) 후 빌드 확인
- [x] Icon Composer 아이콘으로 전환: JuniorDevMistakes/AppIcon.icon (레이어: 앞 반창고, 뒤 버그 / 다크 모드용 밝은 버그). 옛 AppIcon.appiconset 은 지우고 PNG 는 design/icon-drafts/legacy/ 로 옮김
  - 미리보기: design/icon-drafts/v9/N3-icon-composer-renditions.png (기본 · 다크 · 투명 · 틴트)
  - 확인 명령: ictool JuniorDevMistakes/AppIcon.icon --export-image --output-file out.png --platform iOS --rendition Default --width 1024 --height 1024 --scale 1
- [x] docs/icon.png (웹 페이지 아이콘) 교체
- [ ] App Store 스크린샷 · 프로모션 이미지에 옛 아이콘이 들어갔는지 확인
- [ ] 나머지 21개 언어 이름 바꿀지 결정 (지금은 옛 이름 유지: やらかし100, 踩坑100 등)
- [ ] App Store Connect 인앱 상품 이름 "실수 100 PRO" 바꿀지 결정
- [ ] Mac 메뉴 "주니어 개발자의 실수 100 정보" 문구 (24개 언어 키라 보류)
- [ ] 스크린샷 문구(scripts/compose_screenshots.py)에 앱 이름 들어가는지 확인

### 참고
- 원래 컴퓨터에 커밋 안 한 pbxproj 변경이 git stash 에 남아 있음 (Mac Catalyst · iPad 지원 끄기). stash 는 푸시되지 않으므로 다른 컴퓨터에는 없음. 필요 없으면 원래 컴퓨터에서 git stash drop

## 사용성 개선 — 2026-11-17
- [x] 상세 화면 본문 글자 키우기 (.subheadline 회색 → .body 기본색)
- [x] 상세 화면 아래 "이 실수 경험했어요" 큰 버튼 + "다음 실수" 버튼 (목록으로 안 돌아가도 됨, 잠긴 카테고리 전까지)
- [x] 상단 툴바의 이름 없는 체크 원 제거 (아래 버튼으로 대체)
- [x] 회고 삭제 전에 확인, 삭제 버튼 누르는 영역 44pt
- [x] 회고 작성 중 취소 · 아래로 쓸어 닫기 시 버릴지 확인
- [x] 홈에 "이어서 보기" 카드 (아직 체크 안 한 첫 실수)
- [x] 홈에 실수 검색 (제목 · 상황 · 해결 방법, 잠긴 실수는 PRO 안내)
- [x] 목록 체크 원 누르는 영역 26pt → 44pt, 체크할 때 햅틱
- [x] 새 문구 8개 23개 언어 번역 추가 (Localizable.xcstrings)
- [ ] 남은 작은 글자 정리: 배지 · 보조 설명에 .caption · .caption2 · .footnote 가 아직 많음 (전역 규칙은 .body 이상)
- [ ] 회고 기록 수정 기능 (지금은 삭제 후 다시 쓰기만 됨)

## 설정: PRO · 선물하기 · 개발자 응원 — 2026-11-17
- [x] LeeoKit 3.38.1 → 3.44.1 (새 응원 화면 · 선물 화면 틀)
- [x] 설정 맨 위 PRO 칸: 지금 상태 / 업그레이드 / 구매 복원(PRO 아닐 때만), 글자 .body 로
- [x] PRO 선물하기 줄 · 선물 코드 입력 줄 (LeeoGiftStore 를 LeeoStore 없이 혼자 씀, 받으면 평생 이용권)
- [x] 개발자 응원 줄 (LeeoTipJarLink)
- [x] 응원 금액 올림 (.storekit 기준): 작은 2,200 → 4,400 · 중간 5,500 → 11,000 · 큰 11,000 → 33,000원
- [ ] App Store Connect 에서 팁 세 상품 가격을 위 금액으로 바꾸기 (.storekit 은 테스트용이라 실제 가격은 여기서 바뀌지 않음)
- [ ] App Store Connect 에 소모성 상품 com.leeo.JuniorDevMistakes.gift.pro 만들기 (평생 이용권과 같은 값). 없으면 선물하기 줄이 안 보임
  - 2026-12-09: 상품은 만듦 (소모품, 참조 이름 Gift PRO, Apple ID 6844833794, 175개 국가, 한국어 표시 이름 "PRO 선물" · 설명 "PRO 평생 이용권을 선물해요"). 상태 "제출 준비 중".
  - 2026-12-09 가격 넣음: 기준 국가 미국 $19.99, 175개 국가 모두 자동(대한민국 ₩33,000). 평생 이용권(pro.1lifetime)과 똑같은 값.
    근거는 클립키보드 — 거기 선물 상품 gift.pro 가 Pro 평생(com.Ysoup.TokenMemo.pro)과 같은 값이다(둘 다 미국 $26.99 · 대한민국 ₩39,000).
    .storekit 의 39,900원은 테스트용 예시값이라 실제 값과 다르다.
  - 현지화는 한국어만 — 레포에 선물 상품 이름의 다른 언어 글이 없다(클립키보드 gift.pro 도 영어 한 줄뿐).
  - 2026-12-09 심사 스크린샷 올림: docs/iap-review/gift-pro-en.png (1242x2688, 영어 선물 화면, 버튼 "Gift for $19.99").
    DEBUG `-screenshotScene gift -hasSeenOnboarding YES -AppleLanguages "(en)"` 로 iPhone 18 Pro Max 에서 찍음(LeeoGiftView 미리보기 입구에 ASC 실제 가격).
    올린 뒤에도 ASC 상태는 "제출 준비 중" 그대로였다.
  - 남은 것: 다음 버전 제출 때 Gift PRO 를 함께 심사에 추가
- [ ] 평생 이용권(pro.1lifetime)에 일회용 오퍼 코드 만들어 FeedbackHub "선물 코드 묶음"에 채우기
- [ ] Xcode 에서 실행해 설정 화면의 선물 · 응원 줄 눈으로 확인 (simctl 실행은 StoreKit 테스트 상품을 못 불러옴)

## 유료 순간 고치기 (2026-12-28)

- [x] 페이월이 어디서 열렸는지 남김: 분야 카드(`category_<번호>`) · 검색(`search`) · 진행 화면(`free_done`) · 설정(`settings`) · 스토어 링크(`link`)
- [x] 무료 30개를 다 돌아본 사람에게 진행 화면에서 평생 한 번 PRO 제안 카드 (`freeDoneOfferSeen`)
- [x] 릴리즈노트 2026.53.1
- [ ] 빌드 확인 (이 작업에서는 빌드를 돌리지 않았다)
- [ ] 페이월 머리말이 어디서 와도 같다. 문턱별 한 줄은 다음에
- [x] 첫 구독 할인 준비: `JuniorDevMistakes.storekit` 의 연간 구독에 첫 해 반값(₩12,450, 1년, 선결제)을 넣고, 페이월이 자격 확인 뒤 연간 카드와 결제 단추 아래 고지에 첫 해 값과 그 뒤 정가를 보여 준다. 스토어에 할인이 없으면 아무것도 안 보인다 (새 문구 1개, 25개 언어)
- [ ] 사람 할 일: App Store Connect 에서 `com.leeo.JuniorDevMistakes.pro.1yearly` 에 첫 구독 할인 설정 (첫 해 반값, 선결제, 1년)

## 손끝 연출 (LeeoKit 4.5) - 2026-12-30
- [x] LeeoKit 4.5.0 으로 올리고 북마크 터짐 · 숫자 굴림 · 페이월 상품 흐림 전환 · 복원 단추 표시를 넣음 (빌드만 확인)
- [ ] 실기기에서 눈으로 확인: 상세 화면 북마크 터짐 크기, 페이월 상품이 나타나는 전환
