import SwiftUI

/// Signed-in root: two tabs, pick (home) and calendar, with a floating pill tab bar.
struct MainTabsView: View {
    enum Tab { case pick, calendar }

    @State private var tab: Tab = .pick

    var body: some View {
        ZStack(alignment: .bottom) {
            switch tab {
            case .pick: HomeView()
            case .calendar: CalendarView()
            }
            TabPill(tab: $tab)
                .padding(.bottom, 6)
        }
        .ignoresSafeArea(.keyboard)
    }
}

private struct TabPill: View {
    @Binding var tab: MainTabsView.Tab

    var body: some View {
        HStack(spacing: 4) {
            item("pick", systemImage: "fork.knife", .pick)
            item("calendar", systemImage: "calendar", .calendar)
        }
        .padding(5)
        .background(Capsule().fill(.regularMaterial))
        .background(Capsule().fill(Theme.Colors.feather.opacity(0.6)))
        .shadow(color: .black.opacity(0.15), radius: 12, y: 4)
    }

    private func item(_ label: String, systemImage: String, _ value: MainTabsView.Tab) -> some View {
        let selected = tab == value
        return Button {
            Haptics.light()
            tab = value
        } label: {
            Label(label, systemImage: systemImage)
                .font(.system(size: 14, weight: .semibold))
                .foregroundStyle(selected ? Theme.Colors.feather : Theme.Colors.hatGray)
                .padding(.horizontal, 18)
                .frame(height: 44)
                .background(Capsule().fill(selected ? Theme.Colors.crayon : .clear))
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(selected ? .isSelected : [])
    }
}
