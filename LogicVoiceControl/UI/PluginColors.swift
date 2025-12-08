//
//  PluginColors.swift
//  LogicVoiceControl
//
//  Premium DAW plugin color palette
//

import SwiftUI

extension Color {
    // MARK: - Background & Base
    static let pluginBackground = Color(hex: "0A0E1A")
    static let pluginPanel = Color(hex: "121620")
    static let pluginCard = Color(hex: "1A1F2E")
    static let pluginElevated = Color(hex: "252B3A")
    
    // MARK: - Accent Colors (Neon)
    static let neonCyan = Color(hex: "00D9FF")      // Primary actions, Execute mode
    static let neonLime = Color(hex: "00FF88")      // Success, confirmations
    static let neonMagenta = Color(hex: "FF00A8")    // Warnings, important
    static let neonAmber = Color(hex: "FFB800")      // Explain mode, instructions
    static let neonPurple = Color(hex: "6C5CE7")     // Voice mode indicator
    
    // MARK: - Status Colors
    static let statusIdle = Color(hex: "00D9FF")
    static let statusListening = Color(hex: "00FF88")
    static let statusProcessing = Color(hex: "FFB800")
    static let statusError = Color(hex: "FF00A8")
    
    // MARK: - Text Colors
    static let textPrimary = Color(hex: "FFFFFF")
    static let textSecondary = Color(hex: "B8C5D6")
    static let textTertiary = Color(hex: "6B7A8F")
    
    // MARK: - Action Category Colors
    static let categoryTransport = Color(hex: "00D9FF")  // Play/Stop/Record
    static let categoryEditing = Color(hex: "FF8C42")    // Mute/Solo/Undo
    static let categoryEffects = Color(hex: "00FF88")     // Reverb/EQ/Compression
    static let categoryProcessing = Color(hex: "6C5CE7")   // Quantize/Transients
    
    // MARK: - Helper Initializer
    init(hex: String) {
        let hex = hex.trimmingCharacters(in: CharacterSet.alphanumerics.inverted)
        var int: UInt64 = 0
        Scanner(string: hex).scanHexInt64(&int)
        let a, r, g, b: UInt64
        switch hex.count {
        case 3: // RGB (12-bit)
            (a, r, g, b) = (255, (int >> 8) * 17, (int >> 4 & 0xF) * 17, (int & 0xF) * 17)
        case 6: // RGB (24-bit)
            (a, r, g, b) = (255, int >> 16, int >> 8 & 0xFF, int & 0xFF)
        case 8: // ARGB (32-bit)
            (a, r, g, b) = (int >> 24, int >> 16 & 0xFF, int >> 8 & 0xFF, int & 0xFF)
        default:
            (a, r, g, b) = (255, 0, 0, 0)
        }
        self.init(
            .sRGB,
            red: Double(r) / 255,
            green: Double(g) / 255,
            blue: Double(b) / 255,
            opacity: Double(a) / 255
        )
    }
}

// MARK: - Gradient Presets
extension LinearGradient {
    static let pluginBackground = LinearGradient(
        colors: [
            Color(hex: "0A0E1A"),
            Color(hex: "121620"),
            Color(hex: "0A0E1A")
        ],
        startPoint: .topLeading,
        endPoint: .bottomTrailing
    )
    
    static let executeMode = LinearGradient(
        colors: [
            Color.neonCyan,
            Color.neonCyan.opacity(0.7)
        ],
        startPoint: .topLeading,
        endPoint: .bottomTrailing
    )
    
    static let explainMode = LinearGradient(
        colors: [
            Color.neonAmber,
            Color.neonAmber.opacity(0.7)
        ],
        startPoint: .topLeading,
        endPoint: .bottomTrailing
    )
}


