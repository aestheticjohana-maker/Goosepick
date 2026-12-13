import SwiftUI

/// Start a pick: big tappable rows, not a form. One button at the bottom.
struct StartPickView: View {
    @Environment(AppModel.self) private var model
    @Environment(\.dismiss) private var dismiss

    @State private var settings = PickSettings()
    @State private var isLater = false
    @State private var laterDate = Calendar.current.date(byAdding: .hour, value: 2, to: Date()) ?? Date()
    @State private var somewhere = ""
    @State private var usingSomewhere = false
    @State private var showMore = false

    var body: some View {
        VStack(spacing: 0) {
            ScrollView {
                VStack(alignment: .leading, spacing: 26) {
                    Text("start a pick")
                        .gpText(.title)
                        .foregroundStyle(Theme.Colors.crayon)
                        .padding(.top, 28)

                    section("when") {
                        HStack(spacing: 8) {
                            Chip(label: "now", selected: !isLater) { isLater = false }
                            Chip(label: "later", selected: isLater) { isLater = true }
                        }
                        if isLater {
                            DatePicker("", selection: $laterDate, in: Date()..., displayedComponents: [.date, .hourAndMinute])
                                .labelsHidden()
                        }
                    }

                    section("where") {
                        HStack(spacing: 8) {
                            Chip(label: "near me", selected: !usingSomewhere) { usingSomewhere = false }
                            Chip(label: "somewhere else", selected: usingSomewhere) { usingSomewhere = true }
                        }
                        if usingSomewhere {
                            TextField("near campus, downtown, an address...", text: $somewhere)
                                .gpText(.body)
                                .padding(14)
                                .background(RoundedRectangle(cornerRadius: Theme.Layout.rowRadius).fill(Theme.Colors.cream))
                        } else {
                            // Guess: real location permission gets asked here once Google Places is in.
                            Text("we only use this to find spots. friends never see where you are.")
                                .gpText(.small)
                                .foregroundStyle(Theme.Colors.hatGray)
                        }
                    }

                    section("how far") {
                        HStack(spacing: 8) {
                            ForEach(PickDistance.allCases) { d in
                                Chip(label: d.label, selected: settings.distance == d) { settings.distance = d }
                            }
                        }
                    }

                    section("price") {
                        HStack(spacing: 8) {
                            ForEach(1...4, id: \.self) { level in
                                Chip(label: String(repeating: "$", count: level), selected: settings.maxPrice == level) {
                                    settings.maxPrice = level
                                }
                            }
                        }
                    }

                    section("time to swipe") {
                        HStack(spacing: 8) {
                            ForEach(Theme.Defaults.timerChoices, id: \.self) { minutes in
                                Chip(label: "\(minutes) min", selected: settings.minutesToSwipe == minutes) {
                                    settings.minutesToSwipe = minutes
                                }
                            }
                        }
                    }

                    moreSection
                }
                .padding(.horizontal, Theme.Layout.screenPadding)
                .padding(.bottom, 24)
            }

            Button("invite friends") {
                Haptics.light()
                settings.startsAt = isLater ? laterDate : nil
                settings.location = usingSomewhere ? .somewhere(somewhere) : .nearMe
                let chosen = settings
                dismiss()
                // Open the pick right after the sheet closes.
                Task {
                    try? await Task.sleep(nanoseconds: 350_000_000)
                    model.startPick(chosen)
                }
            }
            .buttonStyle(.beak)
            .padding(.horizontal, Theme.Layout.screenPadding)
            .padding(.vertical, 12)
            .background(Theme.Colors.feather)
        }
        .background(Theme.Colors.feather)
        .presentationDragIndicator(.visible)
        .onAppear { settings.maxPrice = model.lastPrice }
    }

    private var moreSection: some View {
        VStack(alignment: .leading, spacing: 18) {
            Button {
                withAnimation(Theme.Motion.spring) { showMore.toggle() }
            } label: {
                HStack {
                    Text("more").gpText(.bodyBold)
                    Spacer()
                    Image(systemName: "chevron.down")
                        .rotationEffect(.degrees(showMore ? 180 : 0))
                }
                .foregroundStyle(Theme.Colors.crayon)
                .padding(16)
                .background(RoundedRectangle(cornerRadius: Theme.Layout.rowRadius).fill(Theme.Colors.cream))
            }
            .buttonStyle(.plain)

            if showMore {
                section("cuisine (nothing picked = everything)") {
                    FlowLayout(spacing: 8) {
                        ForEach(Cuisine.allCases) { c in
                            Chip(label: c.label, selected: settings.cuisines.contains(c)) {
                                settings.cuisines.formSymmetricDifference([c])
                            }
                        }
                    }
                }
                section("dietary") {
                    FlowLayout(spacing: 8) {
                        ForEach(Dietary.allCases) { d in
                            Chip(label: d.label, selected: settings.dietary.contains(d)) {
                                settings.dietary.formSymmetricDifference([d])
                            }
                        }
                    }
                }
                Toggle(isOn: $settings.showWhoLiked) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("show who liked what").gpText(.body).foregroundStyle(Theme.Colors.crayon)
                        Text(settings.showWhoLiked ? "names show after the reveal" : "anonymous, like \"4 of 5 liked this\"")
                            .gpText(.small).foregroundStyle(Theme.Colors.hatGray)
                    }
                }
                .tint(Theme.Colors.beak)
            }
        }
    }

    private func section<Content: View>(_ title: String, @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(title).gpText(.small).foregroundStyle(Theme.Colors.hatGray)
            content()
        }
    }
}
