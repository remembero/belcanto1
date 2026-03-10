# Belcanto1

달력과 AI 대화 기록을 하나로 묶은 하이브리드 앱입니다. 월력·일력, 스케줄 블럭, 일자별 대화 아카이빙을 지원합니다.

## 요구사항

- Xcode 15+
- iOS 17+
- Swift 5.9+

## 빌드 및 실행

1. `Belcanto1.xcodeproj`를 Xcode에서 연다.
2. 시뮬레이터 또는 기기를 선택한 뒤 Run (⌘R).

프로젝트 생성/재생성:

```bash
xcodegen generate
```

## 기능

- **월력**: 화면 전체 월력. 날짜 선택 시 일력으로 이동. 일당 최대 4개 스케줄 블럭(이름만 시간순), 5개 이상이면 4번째 블럭에 +n 표시.
- **일력**: 해당 날짜 스케줄 목록, 스케줄 추가/삭제, 해당 날짜 대화 개수 및 주제 보기.
- **메시지**: 월력/일력 하단 중앙 "메시지" 버튼으로 전체화면 대화. 해당 일자에 대화가 아카이빙됨.
- **주제 아카이빙**: 월력 우측 상단 메뉴에서 "오늘의 주제", "이 주의 주제", "이 달의 주제"로 대화 기록 조회.

## AI 연동

- 기본값: Mock 클라이언트(실제 API 호출 없음).
- 실제 API 사용: 환경변수 `BELCANTO_AI_API_KEY`에 API 키를 설정. (선택) `BELCANTO_AI_BASE_URL`로 엔드포인트 지정. 기본은 OpenAI 호환 `https://api.openai.com` 및 `/v1/chat/completions`.

## 디렉터리 구조

- `Belcanto1/App/` — 앱 진입점
- `Belcanto1/Core/Models/` — SwiftData 모델 (DayEntry, Schedule, Conversation, Message)
- `Belcanto1/Core/AI/` — AI 클라이언트 프로토콜, Mock/OpenAI 구현, 설정
- `Belcanto1/Features/Monthly/` — 월력, 일 셀
- `Belcanto1/Features/Daily/` — 일력, 스케줄 폼
- `Belcanto1/Features/Chat/` — 대화 화면
- `Belcanto1/Features/Archive/` — 주제 아카이빙
