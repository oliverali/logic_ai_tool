# Logic Control AI — Premium DAW Plugin UI Design Specification

## 🎨 Visual Design Language

### Color Palette

**Background & Base:**
- `#0A0E1A` — Deep space black (primary background)
- `#121620` — Slightly lighter black (panel backgrounds)
- `#1A1F2E` — Brushed metal base (card backgrounds)
- `#252B3A` — Elevated surface (hover states)

**Accent Colors (Neon):**
- `#00D9FF` — Electric cyan (primary actions, Execute mode)
- `#00FF88` — Neon lime (success, confirmations)
- `#FF00A8` — Hot magenta (warnings, important)
- `#FFB800` — Amber gold (Explain mode, instructions)
- `#6C5CE7` — Purple haze (voice mode indicator)

**Status Colors:**
- `#00D9FF` — Idle (soft pulse)
- `#00FF88` — Listening (active pulse)
- `#FFB800` — Processing (fast pulse)
- `#FF00A8` — Error (solid)

**Text:**
- `#FFFFFF` — Primary text (high contrast)
- `#B8C5D6` — Secondary text (medium contrast)
- `#6B7A8F` — Tertiary text (low contrast, hints)

### Typography

**Headings:**
- Plugin Title: `SF Pro Display, 24pt, Bold, Tracking: -0.5`
- Section Headers: `SF Pro Text, 14pt, Semibold, Uppercase, Tracking: 1.0`
- Card Titles: `SF Pro Text, 16pt, Medium`

**Body:**
- Primary: `SF Pro Text, 13pt, Regular`
- Secondary: `SF Pro Text, 11pt, Regular`
- Micro: `SF Pro Text, 9pt, Regular, Uppercase, Tracking: 0.5`

### Spacing System

- **Unit:** 4pt base grid
- **Small:** 8pt
- **Medium:** 16pt
- **Large:** 24pt
- **XL:** 32pt

### Shadows & Depth

**Panel Shadow:**
```swift
.shadow(color: .black.opacity(0.4), radius: 8, x: 0, y: 4)
.shadow(color: .black.opacity(0.2), radius: 2, x: 0, y: 1)
```

**Inner Shadow (inset panels):**
```swift
.overlay(
    RoundedRectangle(cornerRadius: 8)
        .strokeBorder(
            LinearGradient(
                colors: [.white.opacity(0.1), .clear],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            ),
            lineWidth: 1
        )
)
```

**Glow Effect:**
```swift
.shadow(color: accentColor.opacity(0.6), radius: 12, x: 0, y: 0)
.shadow(color: accentColor.opacity(0.3), radius: 24, x: 0, y: 0)
```

### Materials & Textures

**Background Gradient:**
```swift
LinearGradient(
    colors: [
        Color(hex: "0A0E1A"),
        Color(hex: "121620"),
        Color(hex: "0A0E1A")
    ],
    startPoint: .topLeading,
    endPoint: .bottomTrailing
)
```

**Panel Material:**
- Base: `Color(hex: "1A1F2E")`
- Overlay: Subtle noise texture (optional, can use `.opacity()` variations)

---

## 📐 Layout Structure

### Top Bar (Plugin Header)
- **Height:** 64pt
- **Components:**
  - Left: Branded title "LOGIC CONTROL AI" (small caps, neon cyan)
  - Center: Status LED (pulsing dot)
  - Right: Compact mode toggles (Input Mode + Execution Mode)

### Central Panel (Command Engine)
- **Height:** Flexible, min 200pt
- **Components:**
  - Large text input field (glowing border when focused)
  - Send button (DAW transport style)
  - Optional waveform visualization (voice mode)

### Output Panel (Feedback Display)
- **Height:** Flexible, min 120pt
- **Components:**
  - Command Card (plugin modulation panel style)
  - Icon + large text interpretation
  - Animated confirmation on action resolve

### Footer
- **Height:** 32pt
- **Components:**
  - Faint helper text
  - Keyboard shortcuts hint

---

## 🎛️ Component Specifications

### Glassy Toggle Switch

**Structure:**
- Rounded pill shape (height: 32pt)
- Background: Dark with subtle gradient
- Active segment: Neon glow with specular highlight
- Inactive segments: Muted, semi-transparent

**Animation:**
- Spring animation (response: 0.3, damping: 0.7)
- Glow pulse on selection

### DAW Transport Button (Send)

**Structure:**
- Circular or rounded square (48x48pt)
- Background: Gradient from accent color to darker variant
- Icon: Play arrow or send symbol
- Glow: Strong when active, soft when idle

**States:**
- Idle: Soft glow, 60% opacity
- Hover: Bright glow, 100% opacity, scale 1.05
- Pressed: Scale 0.95, inner shadow

### Command Card

**Structure:**
- Rounded rectangle (corner radius: 12pt)
- Background: Dark panel with inner shadow
- Left side: Large icon (48x48pt) with category color
- Right side: Command interpretation text
- Border: Subtle glow matching action category

**Categories:**
- Transport (Play/Stop/Record): Cyan `#00D9FF`
- Editing (Mute/Solo/Undo): Orange `#FF8C42`
- Effects (Reverb/EQ/Compression): Green `#00FF88`
- Processing (Quantize/Transients): Purple `#6C5CE7`

### Status LED

**Structure:**
- Circle (12pt diameter)
- Outer glow ring (20pt diameter, 50% opacity)
- Pulsing animation based on status

**Animation:**
- Idle: Slow pulse (2s cycle)
- Listening: Medium pulse (1s cycle)
- Processing: Fast pulse (0.5s cycle)
- Error: Solid, no pulse

### Text Input Field

**Structure:**
- Rounded rectangle (height: 48pt)
- Background: Dark with subtle inner shadow
- Border: 2pt, glows when focused
- Placeholder: Muted text, animated fade

**Focus State:**
- Border color: Accent color with glow
- Background: Slightly lighter
- Shadow: Enhanced glow effect

---

## 🎬 Animation Specifications

### Mode Switch Transition
- Duration: 0.3s
- Easing: Spring (response: 0.3, damping: 0.7)
- Effect: Background color fade + segment slide

### Command Card Entry
- Duration: 0.4s
- Easing: Spring (response: 0.4, damping: 0.8)
- Effect: Slide up from bottom + fade in

### Send Button Press
- Duration: 0.15s
- Easing: Ease out
- Effect: Scale down (0.95) + brief glow flash

### Status LED Pulse
- Duration: Variable (based on status)
- Easing: Ease in-out
- Effect: Opacity + scale animation

### Undo Button
- Duration: 0.3s
- Easing: Spring
- Effect: Rotation (180°) + scale bounce

---

## 🎯 Interaction Patterns

### Hover States
- All interactive elements: Subtle scale (1.02-1.05)
- Glow intensity: Increase by 30%
- Cursor: Pointer

### Press States
- Scale down: 0.95
- Inner shadow: More pronounced
- Glow: Brief flash

### Focus States
- Input fields: Strong border glow
- Tab navigation: Visible focus ring

### Loading States
- Skeleton screens for async operations
- Pulsing placeholder text
- Animated progress indicator

---

## 📱 Responsive Considerations

### Minimum Window Size
- Width: 480pt
- Height: 640pt

### Optimal Window Size
- Width: 600pt
- Height: 800pt

### Component Scaling
- Text: Scales with system font size
- Spacing: Maintains 4pt grid
- Icons: Fixed size (24pt, 32pt, 48pt)

---

## ♿ Accessibility

### Color Contrast
- All text: WCAG AA compliant (4.5:1 minimum)
- Interactive elements: Clear focus indicators

### VoiceOver
- All interactive elements: Descriptive labels
- Status changes: Announcements
- Errors: Clear, actionable messages

### Keyboard Navigation
- Tab order: Logical flow
- Shortcuts: Documented in footer
- Focus management: Clear visual indicators

---

## 🚀 Implementation Notes

### SwiftUI Patterns

**Gradient Background:**
```swift
ZStack {
    LinearGradient(...)
        .ignoresSafeArea()
    // Content
}
```

**Glowing Components:**
```swift
.overlay(
    RoundedRectangle(cornerRadius: 12)
        .stroke(accentColor, lineWidth: 2)
        .blur(radius: 4)
)
.shadow(color: accentColor.opacity(0.6), radius: 12)
```

**Inner Shadow:**
```swift
.background(
    RoundedRectangle(cornerRadius: 12)
        .fill(Color(hex: "1A1F2E"))
        .overlay(
            RoundedRectangle(cornerRadius: 12)
                .strokeBorder(
                    LinearGradient(...),
                    lineWidth: 1
                )
        )
)
```

**Pulsing Animation:**
```swift
@State private var pulseScale: CGFloat = 1.0

Circle()
    .scaleEffect(pulseScale)
    .opacity(2 - pulseScale)
    .onAppear {
        withAnimation(
            Animation.easeInOut(duration: 2)
                .repeatForever(autoreverses: true)
        ) {
            pulseScale = 1.3
        }
    }
```

---

## 📋 Component Checklist

- [x] Design specification
- [ ] Color palette implementation
- [ ] Typography system
- [ ] Glassy toggle switches
- [ ] DAW transport button
- [ ] Command card component
- [ ] Status LED with pulse
- [ ] Glowing text input
- [ ] Animation system
- [ ] Complete layout hierarchy
- [ ] Accessibility features

---

**Version:** 1.0  
**Last Updated:** 2024  
**Designer:** AI Assistant  
**Status:** Ready for Implementation






