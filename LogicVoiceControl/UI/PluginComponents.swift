//
//  PluginComponents.swift
//  LogicVoiceControl
//
//  Premium DAW plugin UI components
//

import SwiftUI
import AppKit

// MARK: - Glassy Toggle Switch
struct PluginToggle: View {
    let options: [String]
    @Binding var selection: Int
    let accentColor: Color
    
    var body: some View {
        HStack(spacing: 0) {
            ForEach(0..<options.count, id: \.self) { index in
                Button(action: {
                    withAnimation(.spring(response: 0.3, dampingFraction: 0.7)) {
                        selection = index
                    }
                }) {
                    Text(options[index])
                        .font(.system(size: 11, weight: .semibold, design: .default))
                        .foregroundColor(selection == index ? .textPrimary : .textSecondary)
                        .frame(maxWidth: .infinity)
                        .frame(height: 32)
                        .background(
                            Group {
                                if selection == index {
                                    RoundedRectangle(cornerRadius: 8)
                                        .fill(accentColor.opacity(0.2))
                                        .overlay(
                                            RoundedRectangle(cornerRadius: 8)
                                                .strokeBorder(accentColor.opacity(0.6), lineWidth: 1.5)
                                        )
                                        .shadow(color: accentColor.opacity(0.4), radius: 8, x: 0, y: 0)
                                } else {
                                    Color.clear
                                }
                            }
                        )
                }
                .buttonStyle(PlainButtonStyle())
            }
        }
        .padding(2)
        .background(
            RoundedRectangle(cornerRadius: 10)
                .fill(Color.pluginCard)
                .overlay(
                    RoundedRectangle(cornerRadius: 10)
                        .strokeBorder(
                            LinearGradient(
                                colors: [.white.opacity(0.1), .clear],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            ),
                            lineWidth: 1
                        )
                )
        )
        .shadow(color: .black.opacity(0.3), radius: 4, x: 0, y: 2)
    }
}

// MARK: - Status LED
struct StatusLED: View {
    let status: SystemStatus
    @State private var pulseScale: CGFloat = 1.0
    @State private var pulseOpacity: Double = 0.6
    
    var statusColor: Color {
        switch status {
        case .idle: return .statusIdle
        case .listening: return .statusListening
        case .processing: return .statusProcessing
        case .executing: return .statusProcessing
        case .error: return .statusError
        }
    }
    
    var pulseDuration: Double {
        switch status {
        case .idle: return 2.0
        case .listening: return 1.0
        case .processing, .executing: return 0.5
        case .error: return 0 // No pulse
        }
    }
    
    var body: some View {
        ZStack {
            // Outer glow ring
            Circle()
                .fill(statusColor.opacity(pulseOpacity))
                .frame(width: 20, height: 20)
                .scaleEffect(pulseScale)
                .blur(radius: 4)
            
            // Inner LED
            Circle()
                .fill(statusColor)
                .frame(width: 12, height: 12)
                .shadow(color: statusColor.opacity(0.8), radius: 8, x: 0, y: 0)
        }
        .onAppear {
            if pulseDuration > 0 {
                withAnimation(
                    Animation.easeInOut(duration: pulseDuration)
                        .repeatForever(autoreverses: true)
                ) {
                    pulseScale = 1.4
                    pulseOpacity = 0.2
                }
            }
        }
        .onChange(of: status) { _ in
            if pulseDuration > 0 {
                withAnimation(
                    Animation.easeInOut(duration: pulseDuration)
                        .repeatForever(autoreverses: true)
                ) {
                    pulseScale = 1.4
                    pulseOpacity = 0.2
                }
            } else {
                pulseScale = 1.0
                pulseOpacity = 0.6
            }
        }
    }
}

// MARK: - DAW Transport Button
struct TransportButton: View {
    let icon: String
    let action: () -> Void
    @State private var isPressed = false
    @State private var isHovered = false
    
    var body: some View {
        Button(action: {
            withAnimation(.easeOut(duration: 0.15)) {
                isPressed = true
            }
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.15) {
                isPressed = false
            }
            action()
        }) {
            Image(systemName: icon)
                .font(.system(size: 18, weight: .semibold))
                .foregroundColor(.textPrimary)
                .frame(width: 48, height: 48)
                .background(
                    ZStack {
                        RoundedRectangle(cornerRadius: 12)
                            .fill(
                                LinearGradient(
                                    colors: [
                                        Color.neonCyan,
                                        Color.neonCyan.opacity(0.7)
                                    ],
                                    startPoint: .topLeading,
                                    endPoint: .bottomTrailing
                                )
                            )
                        
                        RoundedRectangle(cornerRadius: 12)
                            .strokeBorder(
                                LinearGradient(
                                    colors: [
                                        .white.opacity(0.3),
                                        .clear
                                    ],
                                    startPoint: .topLeading,
                                    endPoint: .bottomTrailing
                                ),
                                lineWidth: 1
                            )
                    }
                )
                .shadow(
                    color: isHovered ? Color.neonCyan.opacity(0.6) : Color.neonCyan.opacity(0.3),
                    radius: isHovered ? 16 : 8,
                    x: 0,
                    y: 0
                )
                .scaleEffect(isPressed ? 0.95 : (isHovered ? 1.05 : 1.0))
        }
        .buttonStyle(PlainButtonStyle())
        .onHover { hovering in
            withAnimation(.easeInOut(duration: 0.2)) {
                isHovered = hovering
            }
        }
    }
}

// MARK: - Command Card
struct CommandCard: View {
    let icon: String
    let text: String
    let categoryColor: Color
    
    var body: some View {
        HStack(spacing: 16) {
            // Icon
            ZStack {
                Circle()
                    .fill(categoryColor.opacity(0.2))
                    .frame(width: 48, height: 48)
                
                Image(systemName: icon)
                    .font(.system(size: 24, weight: .semibold))
                    .foregroundColor(categoryColor)
            }
            .shadow(color: categoryColor.opacity(0.4), radius: 8, x: 0, y: 0)
            
            // Text
            Text(text)
                .font(.system(size: 16, weight: .medium, design: .default))
                .foregroundColor(.textPrimary)
                .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(16)
        .background(
            RoundedRectangle(cornerRadius: 12)
                .fill(Color.pluginCard)
                .overlay(
                    RoundedRectangle(cornerRadius: 12)
                        .strokeBorder(
                            LinearGradient(
                                colors: [
                                    categoryColor.opacity(0.3),
                                    categoryColor.opacity(0.1)
                                ],
                                startPoint: .leading,
                                endPoint: .trailing
                            ),
                            lineWidth: 1.5
                        )
                )
        )
        .shadow(color: .black.opacity(0.3), radius: 8, x: 0, y: 4)
        .shadow(color: categoryColor.opacity(0.2), radius: 12, x: 0, y: 0)
    }
}

// MARK: - Glowing Text Input
// Single outer glow ONLY - no inner outline, no focus ring, no borders
struct GlowingTextField: View {
    let placeholder: String
    @Binding var text: String
    @FocusState.Binding var isFocused: Bool
    var onSubmit: (() -> Void)? = nil
    
    @State private var internalFocusState: Bool = false
    
    var body: some View {
        TextFieldNoFocusRing(
            placeholder: placeholder,
            text: $text,
            onFocusChange: { focused in
                internalFocusState = focused
                // Sync with FocusState if possible
                if focused {
                    isFocused = true
                }
            },
            onSubmit: onSubmit
        )
        .font(.system(size: 14, weight: .regular, design: .default))
        .foregroundColor(.textPrimary)
        .padding(.horizontal, 16)
        .padding(.vertical, 14)
        .background(
            RoundedRectangle(cornerRadius: 12)
                .fill(Color.pluginCard)
        )
        .shadow(
            color: (isFocused || internalFocusState) ? Color.neonCyan.opacity(0.5) : .clear,
            radius: (isFocused || internalFocusState) ? 14 : 0,
            x: 0,
            y: 0
        )
    }
}

// Custom TextField that completely disables macOS focus ring
struct TextFieldNoFocusRing: NSViewRepresentable {
    let placeholder: String
    @Binding var text: String
    let onFocusChange: (Bool) -> Void
    let onSubmit: (() -> Void)?
    
    func makeNSView(context: Context) -> NSTextField {
        let textField = NSTextField()
        textField.placeholderString = placeholder
        textField.isBordered = false  // Remove border
        textField.isBezeled = false   // Remove bezel
        textField.focusRingType = .none  // Remove focus ring (this is the key!)
        textField.backgroundColor = .clear
        textField.drawsBackground = false
        textField.font = NSFont.systemFont(ofSize: 14, weight: .regular)
        textField.textColor = NSColor(white: 0.88, alpha: 1.0)  // .textPrimary equivalent
        textField.delegate = context.coordinator
        
        // Track focus changes
        NotificationCenter.default.addObserver(
            forName: NSControl.textDidBeginEditingNotification,
            object: textField,
            queue: .main
        ) { _ in
            DispatchQueue.main.async {
                onFocusChange(true)
            }
        }
        
        NotificationCenter.default.addObserver(
            forName: NSControl.textDidEndEditingNotification,
            object: textField,
            queue: .main
        ) { _ in
            DispatchQueue.main.async {
                onFocusChange(false)
            }
        }
        
        return textField
    }
    
    func updateNSView(_ nsView: NSTextField, context: Context) {
        if nsView.stringValue != text {
            nsView.stringValue = text
        }
        nsView.placeholderString = placeholder
    }
    
    func makeCoordinator() -> Coordinator {
        Coordinator(self)
    }
    
    class Coordinator: NSObject, NSTextFieldDelegate {
        let parent: TextFieldNoFocusRing
        
        init(_ parent: TextFieldNoFocusRing) {
            self.parent = parent
        }
        
        func controlTextDidChange(_ obj: Notification) {
            if let textField = obj.object as? NSTextField {
                parent.text = textField.stringValue
            }
        }
        
        func control(_ control: NSControl, textView: NSTextView, doCommandBy commandSelector: Selector) -> Bool {
            if commandSelector == #selector(NSResponder.insertNewline(_:)) {
                // Return key = submit the command
                // For single-line text fields, Return should always submit
                DispatchQueue.main.async {
                    self.parent.onSubmit?()
                }
                return true  // Return true to indicate we handled the event (prevents default text selection)
            }
            return false
        }
    }
}

// MARK: - Plugin Panel
struct PluginPanel<Content: View>: View {
    let content: Content
    
    init(@ViewBuilder content: () -> Content) {
        self.content = content()
    }
    
    var body: some View {
        content
            .padding(16)
            .background(
                RoundedRectangle(cornerRadius: 12)
                    .fill(Color.pluginCard)
                    .overlay(
                        RoundedRectangle(cornerRadius: 12)
                            .strokeBorder(
                                LinearGradient(
                                    colors: [
                                        .white.opacity(0.1),
                                        .clear
                                    ],
                                    startPoint: .topLeading,
                                    endPoint: .bottomTrailing
                                ),
                                lineWidth: 1
                            )
                    )
            )
            .shadow(color: .black.opacity(0.3), radius: 8, x: 0, y: 4)
            .shadow(color: .black.opacity(0.2), radius: 2, x: 0, y: 1)
    }
}

