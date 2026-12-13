import SwiftUI

/// "Which was better?" A couple of taps puts a place you went on your own top list.
struct RankSheet: View {
    @Environment(AppModel.self) private var model
    @Environment(\.dismiss) private var dismiss
    @State var session: RankSession

    var body: some View {
        VStack(spacing: 16) {
            if let position = session.finalPosition {
                GooseView(size: 90, dancing: true)
                Text("\(session.placeName) is #\(position) on your list")
                    .gpText(.title)
                    .foregroundStyle(Theme.Colors.crayon)
                    .multilineTextAlignment(.center)
                Text("your top spots live on your profile.")
                    .gpText(.small).foregroundStyle(Theme.Colors.hatGray)
                Button("nice") { dismiss() }.buttonStyle(.beak)
            } else if session.middle < model.topSpots.count {
                VStack(spacing: 4) {
                    Text("which was better?").gpText(.title).foregroundStyle(Theme.Colors.crayon)
                    Text("tap the one you liked more. a couple taps and it's ranked.")
                        .gpText(.small).foregroundStyle(Theme.Colors.hatGray)
                        .multilineTextAlignment(.center)
                }
                HStack(spacing: 12) {
                    option(session.placeName, newIsBetter: true)
                    Text("or").gpText(.small).foregroundStyle(Theme.Colors.hatGray)
                    option(model.topSpots[session.middle], newIsBetter: false)
                }
                Button("skip") { dismiss() }
                    .gpText(.small).foregroundStyle(Theme.Colors.hatGray)
            }
        }
        .padding(Theme.Layout.screenPadding)
        .padding(.top, 12)
        .frame(maxWidth: .infinity)
        .background(Theme.Colors.feather)
        .presentationDetents([.height(380)])
        .presentationDragIndicator(.visible)
        .animation(Theme.Motion.spring, value: session.finalPosition)
    }

    private func option(_ name: String, newIsBetter: Bool) -> some View {
        let place = model.restaurant(named: name)
        return Button {
            Haptics.light()
            model.answer(&session, newIsBetter: newIsBetter)
        } label: {
            VStack(spacing: 8) {
                PlacePhotoView(photo: place?.photos.first)
                    .frame(width: 72, height: 72)
                    .clipShape(RoundedRectangle(cornerRadius: 16))
                Text(name).gpText(.bodyBold).foregroundStyle(Theme.Colors.crayon)
                    .multilineTextAlignment(.center).lineLimit(2)
                Text(place?.cuisine.rawValue ?? "").gpText(.small).foregroundStyle(Theme.Colors.hatGray)
            }
            .padding(.vertical, 16)
            .padding(.horizontal, 8)
            .frame(maxWidth: .infinity)
            .background(RoundedRectangle(cornerRadius: 20).fill(Theme.Colors.cream))
            .overlay(RoundedRectangle(cornerRadius: 20).strokeBorder(Theme.Colors.hatLight, lineWidth: 2))
        }
        .buttonStyle(.plain)
    }
}
