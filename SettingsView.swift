import SwiftUI

struct SettingsView: View {
    @Environment(\.dismiss) var dismiss
    
    var body: some View {
        NavigationView {
            ZStack {
                Theme.background.ignoresSafeArea()
                
                ScrollView {
                    VStack(spacing: 0) {
                        Group {
                            SectionHeader(title: "General")
                            SettingsGroup {
                                SettingsRow(icon: "folder", title: "Direct files", value: "Files › On My iPhone › Cachet › Downloads")
                                SettingsRow(icon: "play.rectangle", title: "HLS streams", value: "Saved for playback in Cachet")
                            }
                        }
                        
                        Group {
                            SectionHeader(title: "Downloads")
                            SettingsGroup {
                                SettingsRow(icon: "play.rectangle", title: "Direct media", value: "MP4, MOV, WebM, and audio")
                                SettingsRow(icon: "safari", title: "Video pages", value: "Use the browser to detect streams")
                                SettingsRow(icon: "lock", title: "Protected video", value: "DRM streams cannot be saved")
                            }
                        }
                        
                        Group {
                            SectionHeader(title: "About")
                            SettingsGroup {
                                SettingsRow(title: "Version", value: "1.0.0")
                            }
                        }
                    }
                    .padding(.vertical, 20)
                }
            }
            .navigationTitle("Settings")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Done") { dismiss() }
                        .foregroundColor(Theme.aqua)
                }
            }
            .preferredColorScheme(.dark)
        }
    }
}

struct SettingsGroup<Content: View>: View {
    let content: Content
    init(@ViewBuilder content: () -> Content) { self.content = content() }
    
    var body: some View {
        VStack(spacing: 0) { content }
        .background(Theme.surface)
        .cornerRadius(16)
        .overlay(RoundedRectangle(cornerRadius: 16).stroke(Theme.border, lineWidth: 1))
        .padding(.horizontal, 18)
        .padding(.bottom, 20)
    }
}

struct SettingsRow: View {
    var icon: String? = nil
    let title: String
    let value: String
    
    var body: some View {
        HStack(spacing: 12) {
            if let icon = icon {
                ZStack {
                    RoundedRectangle(cornerRadius: 8).fill(Theme.aquaDeep).frame(width: 30, height: 30)
                    Image(systemName: icon).foregroundColor(Theme.aqua).font(.system(size: 14))
                }
            }
            Text(title).font(.system(size: 14, weight: .medium)).foregroundColor(Theme.textHi)
            Spacer()
            Text(value)
                .font(.system(size: 13))
                .foregroundColor(Theme.textLow)
                .multilineTextAlignment(.trailing)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(.horizontal, 18).padding(.vertical, 14).background(Theme.surface)
    }
}
