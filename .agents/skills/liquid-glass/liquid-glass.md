---
name: liquid-glass
description: iOS 26 Liquid Glass design system guide for SwiftUI, UIKit, AppKit, and WidgetKit. Covers glass effects, morphing transitions, and interactive states.
---

# Liquid Glass Design System (iOS 26+)

iOS 26에서 도입된 새로운 디자인 시스템. 반투명 유리 효과를 통해 깊이감과 계층을 표현한다.

## Basic Glass Effect

```swift
// 기본 Capsule 모양의 Glass Effect
Text("Hello, World!")
    .font(.title)
    .padding()
    .glassEffect()

// 커스텀 모양
Text("Rounded Glass")
    .padding()
    .glassEffect(in: .rect(cornerRadius: 16.0))

// 원형
Image(systemName: "star.fill")
    .frame(width: 60, height: 60)
    .glassEffect(in: .circle)
```

## Interactive Glass

```swift
// 터치 인터랙션이 있는 Glass
Button("Tap Me") {
    // action
}
.glassEffect(.regular.interactive())

// 색상 틴트 + 인터랙티브
Button("Orange Glass") {
    // action
}
.glassEffect(.regular.tint(.orange).interactive())
```

## Button Styles

```swift
// Glass 버튼 스타일
Button("Glass Button") { }
    .buttonStyle(.glass)

// Prominent Glass 버튼
Button("Prominent") { }
    .buttonStyle(.glassProminent)
```

## GlassEffectContainer (다중 효과)

여러 Glass 효과를 그룹으로 묶어 일관된 시각적 처리를 한다.

```swift
GlassEffectContainer(spacing: 40.0) {
    HStack(spacing: 40.0) {
        Image(systemName: "scribble.variable")
            .frame(width: 80.0, height: 80.0)
            .glassEffect()

        Image(systemName: "eraser.fill")
            .frame(width: 80.0, height: 80.0)
            .glassEffect()

        Image(systemName: "lasso")
            .frame(width: 80.0, height: 80.0)
            .glassEffect()
    }
}
```

## Morphing Transitions

Glass 효과에 ID를 부여하여 화면 전환 시 모핑 애니메이션을 적용한다.

```swift
struct MorphingExample: View {
    @State private var selectedTool = "pencil"
    @Namespace private var namespace

    var body: some View {
        HStack(spacing: 20) {
            ForEach(["pencil", "eraser", "lasso"], id: \.self) { tool in
                Image(systemName: tool)
                    .frame(width: 60, height: 60)
                    .glassEffect()
                    .glassEffectID(tool, in: namespace)
                    .onTapGesture {
                        withAnimation(.spring(response: 0.4)) {
                            selectedTool = tool
                        }
                    }
            }
        }
    }
}
```

## UIKit Integration

```swift
// UIKit에서 Liquid Glass 사용
class GlassViewController: UIViewController {
    override func viewDidLoad() {
        super.viewDidLoad()

        let label = UILabel()
        label.text = "Glass Label"

        // UIKit에서는 UIGlassEffect 사용
        if #available(iOS 26.0, *) {
            let glassEffect = UIGlassEffect()
            label.addGlassEffect(glassEffect)
        }
    }
}
```

## WidgetKit Integration

```swift
// 위젯에서 Liquid Glass
struct MyWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "MyWidget", provider: Provider()) { entry in
            VStack {
                Text(entry.title)
                    .glassEffect()
            }
        }
    }
}
```

## Design Guidelines

### DO:
- 배경 콘텐츠 위에 Glass 효과를 사용하여 깊이감 표현
- `GlassEffectContainer`로 관련 요소 그룹핑
- 모핑 트랜지션으로 자연스러운 화면 전환
- Interactive Glass로 터치 피드백 제공

### DON'T:
- 모든 요소에 Glass 효과를 남용하지 않기
- Glass 위에 Glass를 중첩하지 않기 (가독성 저하)
- 텍스트가 많은 영역에 Glass를 사용하지 않기
- 배경이 없는 곳에 Glass를 사용하지 않기 (효과 미미)

## Availability Check

```swift
if #available(iOS 26.0, *) {
    content
        .glassEffect()
} else {
    content
        .background(.ultraThinMaterial)
        .cornerRadius(12)
}
```

---

> Liquid Glass는 iOS 26의 핵심 디자인 변화입니다.
> 사용 시 반드시 Apple Developer Documentation에서 최신 API를 확인하세요.
