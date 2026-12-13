import SwiftUI
import PhotosUI
import UIKit

/// Food calendar: snap what you ate, alone or with friends. Each day with a snap
/// shows the photo as its tile. Entries are listed under the month.
struct CalendarView: View {
    enum Who: String { case me, friends }

    @Environment(AppModel.self) private var model
    @State private var month = Calendar.current.dateInterval(of: .month, for: Date())?.start ?? Date()
    @State private var who: Who = .me
    @State private var selectedDay: Date?
    @State private var snapDay: SnapDay?

    private let cal = Calendar.current
    private let columns = Array(repeating: GridItem(.flexible(), spacing: 6), count: 7)

    var body: some View {
        ZStack(alignment: .bottomTrailing) {
            ScrollView {
                VStack(spacing: 18) {
                    header
                    HStack(spacing: 8) {
                        Chip(label: "me", selected: who == .me) { who = .me; selectedDay = nil }
                        Chip(label: "friends", selected: who == .friends) { who = .friends; selectedDay = nil }
                    }
                    grid
                    entries
                }
                .padding(.horizontal, Theme.Layout.screenPadding)
                .padding(.top, 8)
                .padding(.bottom, 110)   // room for the tab bar
            }
            .background(Theme.Colors.feather)

            Button {
                Haptics.light()
                snapDay = SnapDay(date: Date())
            } label: {
                Image(systemName: "plus")
                    .font(.system(size: 22, weight: .bold))
                    .foregroundStyle(Theme.Colors.onBeak)
                    .frame(width: 58, height: 58)
                    .background(Circle().fill(Theme.Colors.beak))
                    .shadow(color: Theme.Colors.beak.opacity(0.4), radius: 10, y: 6)
            }
            .accessibilityLabel("snap your food")
            .padding(.trailing, Theme.Layout.screenPadding)
            .padding(.bottom, 72)
        }
        .sheet(item: $snapDay) { day in
            SnapSheet(day: day.date)
        }
    }

    // MARK: Month header

    private var header: some View {
        HStack {
            monthButton("chevron.left", by: -1, label: "previous month")
            Spacer()
            Text(monthTitle)
                .font(.system(size: 28, weight: .bold))
                .tracking(-0.56)
                .foregroundStyle(Theme.Colors.crayon)
            Spacer()
            monthButton("chevron.right", by: 1, label: "next month")
        }
    }

    private var monthTitle: String {
        let sameYear = cal.component(.year, from: month) == cal.component(.year, from: Date())
        return month.formatted(.dateTime.month(.wide).year(sameYear ? .omitted : .defaultDigits)).lowercased()
    }

    private func monthButton(_ symbol: String, by step: Int, label: String) -> some View {
        Button {
            if let next = cal.date(byAdding: .month, value: step, to: month) {
                withAnimation(Theme.Motion.spring) { month = next; selectedDay = nil }
            }
        } label: {
            Image(systemName: symbol)
                .font(.system(size: 15, weight: .bold))
                .foregroundStyle(Theme.Colors.crayon)
                .frame(width: 40, height: 40)
                .background(Circle().fill(Theme.Colors.cream))
        }
        .accessibilityLabel(label)
    }

    // MARK: Grid

    private var visibleSnaps: [FoodSnap] {
        model.snaps
            .filter { who == .me ? $0.authorID == "me" : $0.authorID != "me" }
            .sorted { $0.date > $1.date }
    }

    private var grid: some View {
        let snapsByDay = Dictionary(grouping: visibleSnaps) { cal.startOfDay(for: $0.date) }
        let today = cal.startOfDay(for: Date())
        let dayCount = cal.range(of: .day, in: .month, for: month)?.count ?? 30
        // Sunday-first weeks: blank cells before the 1st.
        let leading = cal.component(.weekday, from: month) - 1

        return LazyVGrid(columns: columns, spacing: 6) {
            ForEach(Array(["S", "M", "T", "W", "T", "F", "S"].enumerated()), id: \.offset) { _, d in
                Text(d).gpText(.small).foregroundStyle(Theme.Colors.hatGray)
            }
            ForEach(0..<leading, id: \.self) { _ in Color.clear.frame(height: 1) }
            ForEach(1...dayCount, id: \.self) { n in
                let date = cal.date(byAdding: .day, value: n - 1, to: month) ?? month
                let daySnaps = snapsByDay[date] ?? []
                DayTile(number: n, snaps: daySnaps,
                        isToday: date == today,
                        isSelected: selectedDay == date,
                        isFuture: date > today) {
                    if !daySnaps.isEmpty {
                        withAnimation(Theme.Motion.spring) { selectedDay = selectedDay == date ? nil : date }
                    } else if who == .me {
                        snapDay = SnapDay(date: date)
                    }
                }
            }
        }
    }

    // MARK: Entries under the month

    private var entries: some View {
        let shown = visibleSnaps.filter {
            cal.isDate($0.date, equalTo: month, toGranularity: .month)
                && (selectedDay == nil || cal.isDate($0.date, inSameDayAs: selectedDay!))
        }
        let days = Dictionary(grouping: shown) { cal.startOfDay(for: $0.date) }
            .sorted { $0.key > $1.key }

        return VStack(alignment: .leading, spacing: 10) {
            if let selectedDay {
                HStack {
                    Text(selectedDay.formatted(.dateTime.month(.abbreviated).day()))
                        .gpText(.bodyBold).foregroundStyle(Theme.Colors.crayon)
                    Spacer()
                    Button("show all") { withAnimation(Theme.Motion.spring) { self.selectedDay = nil } }
                        .font(.system(size: 13, weight: .bold))
                        .foregroundStyle(Theme.Colors.deepBeak)
                }
            }
            if shown.isEmpty {
                Text(who == .me ? "no snaps yet. tap + after you eat." : "no snaps from friends this month.")
                    .gpText(.body)
                    .foregroundStyle(Theme.Colors.hatGray)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 10)
            }
            ForEach(days, id: \.key) { entry in
                Text(entry.key.formatted(.dateTime.month(.abbreviated).day()))
                    .gpText(.small).foregroundStyle(Theme.Colors.hatGray)
                    .padding(.top, 4)
                ForEach(entry.value) { snap in
                    SnapRow(snap: snap, showAuthor: who == .friends)
                }
            }
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(RoundedRectangle(cornerRadius: Theme.Layout.cardRadius).fill(Theme.Colors.cream))
    }
}

/// Wraps a date so it can drive `.sheet(item:)`.
struct SnapDay: Identifiable {
    let date: Date
    var id: Date { date }
}

// MARK: - Pieces

private struct DayTile: View {
    let number: Int
    let snaps: [FoodSnap]
    let isToday: Bool
    let isSelected: Bool
    let isFuture: Bool
    let action: () -> Void

    var body: some View {
        Button(action: { Haptics.light(); action() }) {
            ZStack(alignment: .topTrailing) {
                RoundedRectangle(cornerRadius: 14).fill(Theme.Colors.cream)
                if let first = snaps.first {
                    SnapPhoto(snap: first, emojiSize: 24)
                } else {
                    Text("\(number)")
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundStyle(Theme.Colors.crayon)
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                }
                if snaps.count > 1 {
                    Text("\(snaps.count)")
                        .font(.system(size: 10, weight: .bold))
                        .foregroundStyle(Theme.Colors.onBeak)
                        .padding(.horizontal, 5)
                        .frame(minWidth: 16, minHeight: 16)
                        .background(Capsule().fill(Theme.Colors.beak))
                        .padding(4)
                }
            }
            .aspectRatio(1 / 1.12, contentMode: .fit)
            .clipShape(RoundedRectangle(cornerRadius: 14))
            .overlay {
                RoundedRectangle(cornerRadius: 14)
                    .strokeBorder(isSelected ? Theme.Colors.crayon : (isToday ? Theme.Colors.beak : .clear),
                                  lineWidth: isSelected ? 3 : 2)
            }
            .opacity(isFuture ? 0.4 : 1)
        }
        .buttonStyle(.plain)
        .disabled(isFuture)
        .accessibilityLabel("day \(number)\(snaps.isEmpty ? "" : ", \(snaps.count) snap\(snaps.count == 1 ? "" : "s")")")
    }
}

/// The snap's photo, or a warm placeholder with a food emoji for sample snaps.
struct SnapPhoto: View {
    let snap: FoodSnap
    var emojiSize: CGFloat = 26

    var body: some View {
        if let data = snap.photoData, let image = UIImage(data: data) {
            Image(uiImage: image).resizable().scaledToFill()
        } else if case .placeholder(let symbol, let hue) = snap.placeholder {
            ZStack {
                LinearGradient(colors: [Color(hue: hue, saturation: 0.45, brightness: 0.55),
                                        Color(hue: (hue + 0.08).truncatingRemainder(dividingBy: 1), saturation: 0.55, brightness: 0.3)],
                               startPoint: .topLeading, endPoint: .bottomTrailing)
                Text(symbol).font(.system(size: emojiSize))
            }
        } else {
            Theme.Colors.creamsicle
        }
    }
}

private struct SnapRow: View {
    @Environment(AppModel.self) private var model
    let snap: FoodSnap
    let showAuthor: Bool

    var body: some View {
        HStack(spacing: 12) {
            SnapPhoto(snap: snap, emojiSize: 26)
                .frame(width: 52, height: 52)
                .clipShape(RoundedRectangle(cornerRadius: 14))
            VStack(alignment: .leading, spacing: 2) {
                (Text(showAuthor ? "\(name(snap.authorID)) · " : "").bold()
                 + Text(snap.what)
                 + Text(snap.place.isEmpty ? "" : " at \(snap.place)").foregroundColor(Theme.Colors.hatGray))
                    .gpText(.body)
                    .foregroundStyle(Theme.Colors.crayon)
                Text("\(snap.date.formatted(date: .omitted, time: .shortened).lowercased()) · \(withLine)")
                    .gpText(.small)
                    .foregroundStyle(Theme.Colors.hatGray)
            }
            Spacer(minLength: 0)
            if showAuthor, let author = model.friend(snap.authorID) {
                AvatarView(friend: author, size: 32)
            }
        }
    }

    private func name(_ id: String) -> String {
        id == "me" ? "you" : (model.friend(id)?.firstName ?? "a friend")
    }

    /// "with Maya and Jake" / "with you, Maya and 2 others" / "just you" / "solo"
    private var withLine: String {
        var names = snap.withIDs.filter { $0 != "me" }.map(name)
        if snap.withIDs.contains("me") { names.insert("you", at: 0) }
        if names.isEmpty { return showAuthor ? "solo" : "just you" }
        switch names.count {
        case 1: return "with \(names[0])"
        case 2: return "with \(names[0]) and \(names[1])"
        default:
            let others = names.count - 2
            return "with \(names[0]), \(names[1]) and \(others) other\(others == 1 ? "" : "s")"
        }
    }
}

// MARK: - Snap your food

struct SnapSheet: View {
    @Environment(AppModel.self) private var model
    @Environment(\.dismiss) private var dismiss

    @State var day: Date
    @State private var photoData: Data?
    @State private var pickerItem: PhotosPickerItem?
    @State private var showingCamera = false
    @State private var what = ""
    @State private var place = ""
    @State private var withIDs: [String] = []

    init(day: Date) {
        _day = State(initialValue: day)
    }

    private var recentPlaces: [String] {
        var seen = Set<String>()
        return model.history.map(\.winner.name).filter { seen.insert($0).inserted }.prefix(3).map { $0 }
    }

    var body: some View {
        VStack(spacing: 0) {
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    Text("snap your food").gpText(.title).foregroundStyle(Theme.Colors.crayon)
                        .padding(.top, 28)

                    photoArea

                    section("what'd you eat?") {
                        field("tacos, boba, a whole pizza...", text: $what)
                    }

                    section("where? (optional)") {
                        if !recentPlaces.isEmpty {
                            FlowLayout(spacing: 8) {
                                ForEach(recentPlaces, id: \.self) { name in
                                    Chip(label: name, selected: place == name) { place = place == name ? "" : name }
                                }
                            }
                        }
                        field("place name", text: $place)
                    }

                    section("who with?") {
                        FlowLayout(spacing: 8) {
                            Chip(label: "just me", selected: withIDs.isEmpty) { withIDs = [] }
                            ForEach(model.friends) { friend in
                                Chip(label: friend.firstName, selected: withIDs.contains(friend.id)) {
                                    if let i = withIDs.firstIndex(of: friend.id) { withIDs.remove(at: i) } else { withIDs.append(friend.id) }
                                }
                            }
                        }
                    }

                    section("when") {
                        DatePicker("", selection: $day, in: ...Date(), displayedComponents: .date)
                            .labelsHidden()
                    }
                }
                .padding(.horizontal, Theme.Layout.screenPadding)
                .padding(.bottom, 24)
            }

            Button("add to calendar") {
                Haptics.success()
                model.addSnap(photo: photoData, what: what.trimmingCharacters(in: .whitespaces),
                              place: place.trimmingCharacters(in: .whitespaces), with: withIDs, on: day)
                dismiss()
            }
            .buttonStyle(.beak)
            .disabled(what.trimmingCharacters(in: .whitespaces).isEmpty)
            .padding(.horizontal, Theme.Layout.screenPadding)
            .padding(.vertical, 12)
        }
        .background(Theme.Colors.feather)
        .presentationDragIndicator(.visible)
        .onChange(of: pickerItem) { _, item in
            Task {
                if let data = try? await item?.loadTransferable(type: Data.self) {
                    photoData = ImageShrinker.jpeg(from: data)
                }
            }
        }
        .fullScreenCover(isPresented: $showingCamera) {
            CameraPicker { image in
                photoData = ImageShrinker.jpeg(from: image)
            }
            .ignoresSafeArea()
        }
    }

    private var photoArea: some View {
        VStack(spacing: 10) {
            ZStack {
                RoundedRectangle(cornerRadius: Theme.Layout.cardRadius)
                    .strokeBorder(Theme.Colors.hatLight, style: StrokeStyle(lineWidth: 2, dash: [6, 5]))
                if let photoData, let image = UIImage(data: photoData) {
                    Image(uiImage: image).resizable().scaledToFill()
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                        .clipShape(RoundedRectangle(cornerRadius: Theme.Layout.cardRadius))
                } else {
                    VStack(spacing: 6) {
                        Image(systemName: "camera").font(.system(size: 28))
                        Text("add a photo").gpText(.bodyBold).foregroundStyle(Theme.Colors.crayon)
                    }
                    .foregroundStyle(Theme.Colors.hatGray)
                }
            }
            .frame(height: 190)
            .contentShape(Rectangle())
            .onTapGesture { if CameraPicker.isAvailable { showingCamera = true } }

            HStack(spacing: Theme.Layout.gap) {
                if CameraPicker.isAvailable {
                    Button("take a photo") { showingCamera = true }
                        .buttonStyle(.outline)
                }
                PhotosPicker(selection: $pickerItem, matching: .images) {
                    Text("camera roll")
                        .gpText(.bodyBold)
                        .foregroundStyle(Theme.Colors.crayon)
                        .frame(maxWidth: .infinity, minHeight: Theme.Layout.buttonHeight)
                        .background(Capsule().strokeBorder(Theme.Colors.crayon.opacity(0.85), lineWidth: 1.5))
                }
                .buttonStyle(.plain)
            }
        }
    }

    private func section<Content: View>(_ title: String, @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(title).gpText(.small).foregroundStyle(Theme.Colors.hatGray)
            content()
        }
    }

    private func field(_ placeholder: String, text: Binding<String>) -> some View {
        TextField(placeholder, text: text)
            .gpText(.body)
            .padding(14)
            .background(RoundedRectangle(cornerRadius: Theme.Layout.rowRadius).fill(Theme.Colors.cream))
    }
}

// MARK: - Camera and image helpers

/// The system camera. Needs NSCameraUsageDescription (set in the project's build settings).
struct CameraPicker: UIViewControllerRepresentable {
    static var isAvailable: Bool { UIImagePickerController.isSourceTypeAvailable(.camera) }

    let onImage: (UIImage) -> Void
    @Environment(\.dismiss) private var dismiss

    func makeUIViewController(context: Context) -> UIImagePickerController {
        let picker = UIImagePickerController()
        picker.sourceType = .camera
        picker.delegate = context.coordinator
        return picker
    }

    func updateUIViewController(_ uiViewController: UIImagePickerController, context: Context) {}

    func makeCoordinator() -> Coordinator { Coordinator(self) }

    final class Coordinator: NSObject, UIImagePickerControllerDelegate, UINavigationControllerDelegate {
        let parent: CameraPicker
        init(_ parent: CameraPicker) { self.parent = parent }

        func imagePickerController(_ picker: UIImagePickerController,
                                   didFinishPickingMediaWithInfo info: [UIImagePickerController.InfoKey: Any]) {
            if let image = info[.originalImage] as? UIImage { parent.onImage(image) }
            parent.dismiss()
        }

        func imagePickerControllerDidCancel(_ picker: UIImagePickerController) {
            parent.dismiss()
        }
    }
}

/// Shrinks photos before saving so the calendar stays light. Longest side about 1000 px.
enum ImageShrinker {
    static func jpeg(from data: Data) -> Data? {
        guard let image = UIImage(data: data) else { return nil }
        return jpeg(from: image)
    }

    static func jpeg(from image: UIImage) -> Data? {
        let maxSide: CGFloat = 1000
        let scale = min(1, maxSide / max(image.size.width, image.size.height))
        let size = CGSize(width: image.size.width * scale, height: image.size.height * scale)
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        let resized = UIGraphicsImageRenderer(size: size, format: format).image { _ in
            image.draw(in: CGRect(origin: .zero, size: size))
        }
        return resized.jpegData(compressionQuality: 0.8)
    }
}
