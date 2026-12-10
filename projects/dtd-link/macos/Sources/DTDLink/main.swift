import SwiftUI

@main
struct DTDLinkApp: App {
    var body: some Scene {
        WindowGroup {
            DashboardView()
                .preferredColorScheme(.dark)
                .frame(minWidth: 760, minHeight: 520)
        }
        .windowStyle(.titleBar)
    }
}

struct DashboardView: View {
    @State private var selectedTab = "Overview"

    private let tabs = ["Overview", "Transfer", "Devices", "Settings"]

    var body: some View {
        HStack(spacing: 0) {
            VStack(alignment: .leading, spacing: 18) {
                HStack(spacing: 10) {
                    Image(systemName: "point.3.connected.trianglepath.dotted")
                        .font(.system(size: 25, weight: .semibold))
                        .foregroundStyle(.cyan)
                    VStack(alignment: .leading, spacing: 2) {
                        Text("DTD LINK").font(.headline)
                        Text("CONNECT EVERYTHING").font(.system(size: 9, weight: .bold)).tracking(1.5).foregroundStyle(.secondary)
                    }
                }
                Divider().overlay(.white.opacity(0.12))
                ForEach(tabs, id: \.self) { tab in
                    Button {
                        selectedTab = tab
                    } label: {
                        Label(tab, systemImage: icon(for: tab))
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .padding(10)
                            .background(selectedTab == tab ? Color.cyan.opacity(0.16) : .clear, in: RoundedRectangle(cornerRadius: 10))
                    }
                    .buttonStyle(.plain)
                }
                Spacer()
                Text("A quality product of DTD Group")
                    .font(.caption2)
                    .foregroundStyle(.secondary)
            }
            .padding(20)
            .frame(width: 220)
            .background(Color(red: 0.035, green: 0.055, blue: 0.12))

            VStack(alignment: .leading, spacing: 22) {
                HStack {
                    VStack(alignment: .leading, spacing: 4) {
                        Text(selectedTab).font(.largeTitle.bold())
                        Text("Your phone and Mac, working together.")
                            .foregroundStyle(.secondary)
                    }
                    Spacer()
                    Label("Not connected", systemImage: "circle.slash")
                        .font(.caption.weight(.medium))
                        .padding(.horizontal, 12).padding(.vertical, 8)
                        .background(.white.opacity(0.07), in: Capsule())
                }

                if selectedTab == "Overview" {
                    VStack(alignment: .leading, spacing: 16) {
                        Image(systemName: "iphone.and.macbook")
                            .font(.system(size: 54))
                            .foregroundStyle(.cyan)
                        Text("Connect your Android phone")
                            .font(.title2.bold())
                        Text("Secure QR pairing and device discovery are the next implementation milestone. This preview does not connect to a phone yet.")
                            .foregroundStyle(.secondary)
                            .frame(maxWidth: 520, alignment: .leading)
                        Button("Pair a device") { }
                            .buttonStyle(.borderedProminent)
                            .tint(.cyan)
                            .disabled(true)
                        Text("Pairing is not available in this foundation build.")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .center)
                    .padding(28)
                    .background(.white.opacity(0.035), in: RoundedRectangle(cornerRadius: 20))
                } else {
                    VStack(spacing: 12) {
                        Image(systemName: icon(for: selectedTab))
                            .font(.system(size: 42))
                            .foregroundStyle(.cyan)
                        Text(selectedTab).font(.title2.bold())
                        Text("This module will be enabled in a later development milestone.")
                            .foregroundStyle(.secondary)
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                }
                Spacer(minLength: 0)
            }
            .padding(30)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(Color(red: 0.025, green: 0.035, blue: 0.08))
        }
    }

    private func icon(for tab: String) -> String {
        switch tab {
        case "Transfer": return "arrow.left.arrow.right"
        case "Devices": return "desktopcomputer"
        case "Settings": return "gearshape"
        default: return "square.grid.2x2"
        }
    }
}
