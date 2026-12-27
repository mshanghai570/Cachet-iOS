---
name: foundation-models
description: iOS 26 FoundationModels framework guide for on-device LLM integration. Covers model availability, guided generation, streaming, and tool calling.
---

# FoundationModels Framework (iOS 26+)

온디바이스 LLM 프레임워크. Apple Intelligence를 통해 프라이버시를 보장하면서 AI 기능을 앱에 통합한다.

## Model Availability Check

사용 전 반드시 모델 가용성을 확인한다.

```swift
import FoundationModels

private var model = SystemLanguageModel.default

func checkAvailability() {
    switch model.availability {
    case .available:
        // AI 기능 UI 표시
        showAIFeatures()

    case .unavailable(.deviceNotEligible):
        // 디바이스 미지원 (A17 Pro 이상 필요)
        showFallbackUI()

    case .unavailable(.appleIntelligenceNotEnabled):
        // Apple Intelligence 비활성화 상태
        showEnableIntelligencePrompt()

    case .unavailable(.modelNotReady):
        // 모델 다운로드 중 또는 준비 안됨
        showDownloadingUI()

    @unknown default:
        showFallbackUI()
    }
}
```

## Basic Text Generation

```swift
import FoundationModels

let session = LanguageModelSession()

// 단순 텍스트 생성
let response = try await session.respond(to: "고양이에 대한 재미있는 사실 하나 알려줘")
print(response.content)  // .content로 접근!
```

## Guided Generation (구조화된 출력)

`@Generable` 매크로로 구조화된 출력을 강제한다.

```swift
@Generable(description: "고양이 프로필 정보")
struct CatProfile {
    var name: String

    @Guide(description: "고양이 나이 (0~20세)", .range(0...20))
    var age: Int

    @Guide(description: "성격을 한 문장으로 설명")
    var personality: String
}

// 구조화된 응답 생성
let response = try await session.respond(
    to: "귀여운 구조 고양이 프로필을 생성해줘",
    generating: CatProfile.self
)

let profile = response.content  // CatProfile 타입
print(profile.name)        // "나비"
print(profile.age)         // 3
print(profile.personality) // "호기심 많고 사람을 잘 따르는 성격"
```

### @Generable 규칙

```swift
// ✅ 지원되는 타입
@Generable
struct Recipe {
    var title: String           // String
    var cookingTime: Int        // Int
    var isVegetarian: Bool      // Bool
    var rating: Double          // Double

    @Guide(.range(1...10))
    var difficulty: Int         // 범위 제한

    @Guide(.options(["한식", "중식", "양식", "일식"]))
    var category: String        // 옵션 제한
}

// ✅ 중첩 Generable
@Generable
struct Ingredient {
    var name: String
    var amount: String
}

@Generable
struct RecipeWithIngredients {
    var title: String
    var ingredients: [Ingredient]  // 중첩 배열
}
```

## Snapshot Streaming

실시간 스트리밍으로 부분 생성 결과를 표시한다.

```swift
@Generable
struct TripIdeas {
    var destination: String
    var activities: [String]
    var estimatedBudget: Int
}

let stream = session.streamResponse(
    to: "서울 근교 주말 여행 추천",
    generating: TripIdeas.self
)

for try await partial in stream {
    // partial: 부분 생성 타입 (모든 프로퍼티가 옵셔널)
    if let destination = partial.destination {
        updateDestinationUI(destination)
    }
    if let activities = partial.activities {
        updateActivitiesUI(activities)
    }
}
```

### SwiftUI에서 Streaming

```swift
struct AIGeneratorView: View {
    @State private var result: TripIdeas?
    @State private var isGenerating = false

    var body: some View {
        VStack {
            if let result {
                Text(result.destination)
                ForEach(result.activities, id: \.self) { activity in
                    Text(activity)
                }
            }

            Button("Generate") {
                Task {
                    isGenerating = true
                    defer { isGenerating = false }

                    let stream = session.streamResponse(
                        to: "여행 추천",
                        generating: TripIdeas.self
                    )

                    for try await partial in stream {
                        // UI 자동 업데이트 (@Observable 또는 @State)
                        if let dest = partial.destination {
                            result = TripIdeas(
                                destination: dest,
                                activities: partial.activities ?? [],
                                estimatedBudget: partial.estimatedBudget ?? 0
                            )
                        }
                    }
                }
            }
            .disabled(isGenerating)
        }
    }
}
```

## Tool Calling

모델이 외부 함수를 호출할 수 있게 한다.

```swift
@Tool(description: "현재 날씨 정보를 가져옵니다")
func getWeather(city: String) async throws -> String {
    let weather = try await weatherService.fetch(city: city)
    return "\(city): \(weather.temperature)°C, \(weather.condition)"
}

let session = LanguageModelSession(tools: [getWeather])
let response = try await session.respond(to: "서울 날씨 어때?")
// 모델이 getWeather 도구를 호출하고 결과를 기반으로 응답
```

## Session Management

```swift
// 대화 세션 관리
let session = LanguageModelSession()

// 첫 번째 메시지
let response1 = try await session.respond(to: "나는 고양이를 좋아해")

// 두 번째 메시지 (이전 컨텍스트 유지)
let response2 = try await session.respond(to: "왜 그런지 설명해줘")

// 세션 초기화
session.reset()
```

## Error Handling

```swift
do {
    let response = try await session.respond(to: prompt)
    handleResponse(response.content)
} catch let error as LanguageModelSession.GenerationError {
    switch error {
    case .modelNotAvailable:
        showModelUnavailable()
    case .contentFiltered:
        showContentFilteredMessage()
    case .tokenLimitExceeded:
        showTruncationWarning()
    @unknown default:
        showGenericError()
    }
} catch {
    showGenericError()
}
```

## Best Practices

### DO:
- 항상 모델 가용성을 먼저 확인
- `@Generable`로 구조화된 출력 사용 (자유 텍스트보다 안정적)
- Streaming으로 사용자 대기 시간 최소화
- 에러 핸들링 (디바이스 미지원, 콘텐츠 필터 등)
- 프라이버시 보장: 온디바이스 처리 강조 UI

### DON'T:
- 모델 가용성 확인 없이 AI 기능 표시하지 않기
- 민감한 개인정보를 프롬프트에 포함하지 않기
- 모델 응답을 무조건 신뢰하지 않기 (Hallucination 가능)
- 대량 텍스트 생성에 의존하지 않기 (온디바이스 모델 제한)
- Streaming 없이 긴 생성을 시작하지 않기 (사용자 경험 저하)

## Availability

```swift
if #available(iOS 26.0, *) {
    // FoundationModels 사용
} else {
    // 서버 사이드 AI API 폴백 또는 기능 비활성화
}
```

---

> FoundationModels는 iOS 26의 핵심 AI 프레임워크입니다.
> 온디바이스 처리로 프라이버시를 보장하면서도 구조화된 AI 기능을 구현할 수 있습니다.
> 반드시 Apple Developer Documentation에서 최신 API를 확인하세요.
