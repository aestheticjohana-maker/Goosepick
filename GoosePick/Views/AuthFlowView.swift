import SwiftUI

/// Sign up and log in. Phone or email, then a 6-digit code. No passwords.
/// Sign up adds a third step: first name and username. Must be 13 or older.
struct AuthFlowView: View {
    enum Mode: String, Identifiable {
        case signUp, logIn
        var id: String { rawValue }
    }

    private enum Step { case contact, code, profile }
    private enum Method { case phone, email }

    @Environment(AppModel.self) private var model
    @Environment(\.dismiss) private var dismiss

    @State private var mode: Mode
    @State private var step: Step = .contact
    @State private var method: Method = .phone
    @State private var contact = ""
    @State private var isOldEnough = false
    @State private var code = ""
    @State private var codeIsWrong = false
    @State private var checking = false
    @State private var firstName = ""
    @State private var username = ""
    @FocusState private var focused: Bool

    init(mode: Mode) {
        _mode = State(initialValue: mode)
    }

    private var isSignUp: Bool { mode == .signUp }

    /// Close this screen first, then sign in, so home appears after the cover slides away.
    private func finish(_ signIn: @escaping () -> Void) {
        Haptics.success()
        dismiss()
        Task {
            try? await Task.sleep(nanoseconds: 350_000_000)
            signIn()
        }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack {
                Button(action: back) {
                    Image(systemName: "chevron.left")
                        .font(.system(size: 16, weight: .bold))
                        .foregroundStyle(Theme.Colors.crayon)
                        .frame(width: 40, height: 40)
                        .background(Circle().fill(Theme.Colors.cream))
                }
                .accessibilityLabel("back")
                Spacer()
                ThemeToggle()
            }
            .padding(.top, 8)

            switch step {
            case .contact: contactStep
            case .code: codeStep
            case .profile: profileStep
            }
        }
        .padding(.horizontal, Theme.Layout.screenPadding)
        .padding(.bottom, 16)
        .background(Theme.Colors.feather.ignoresSafeArea())
        .animation(Theme.Motion.spring, value: step)
        .onAppear { focused = true }
    }

    // MARK: Step 1: phone or email

    private var contactIsValid: Bool {
        let trimmed = contact.trimmingCharacters(in: .whitespaces)
        let looksRight = method == .phone
            ? trimmed.filter(\.isNumber).count >= 7
            : trimmed.contains("@") && trimmed.contains(".")
        return looksRight && (!isSignUp || isOldEnough)
    }

    @ViewBuilder private var contactStep: some View {
        Text(isSignUp ? "make an account" : "welcome back")
            .gpText(.bigMoment).foregroundStyle(Theme.Colors.crayon)
        Text(isSignUp ? "we'll text or email you a code. no passwords." : "enter the phone or email you signed up with.")
            .gpText(.body).foregroundStyle(Theme.Colors.hatGray)

        HStack(spacing: 8) {
            Chip(label: "phone", selected: method == .phone) { method = .phone; contact = "" }
            Chip(label: "email", selected: method == .email) { method = .email; contact = "" }
        }

        TextField(method == .phone ? "(555) 555-0123" : "you@school.edu", text: $contact)
            .keyboardType(method == .phone ? .phonePad : .emailAddress)
            .textContentType(method == .phone ? .telephoneNumber : .emailAddress)
            .textInputAutocapitalization(.never)
            .autocorrectionDisabled()
            .focused($focused)
            .gpText(.body)
            .padding(14)
            .background(RoundedRectangle(cornerRadius: Theme.Layout.rowRadius).fill(Theme.Colors.cream))

        if isSignUp {
            // Guess: a simple checkbox for now. The brief sets 13+ as the minimum age.
            Button {
                Haptics.light()
                isOldEnough.toggle()
            } label: {
                HStack(spacing: 10) {
                    Image(systemName: isOldEnough ? "checkmark.square.fill" : "square")
                        .font(.system(size: 20))
                        .foregroundStyle(isOldEnough ? Theme.Colors.beak : Theme.Colors.hatLight)
                    Text("I'm 13 or older").gpText(.body).foregroundStyle(Theme.Colors.crayon)
                }
            }
            .buttonStyle(.plain)
        }

        Spacer()

        Button("send code") {
            Haptics.light()
            code = ""
            step = .code
        }
        .buttonStyle(.beak)
        .disabled(!contactIsValid)

        Button {
            mode = isSignUp ? .logIn : .signUp
        } label: {
            (Text(isSignUp ? "already have an account? " : "new here? ")
                .foregroundColor(Theme.Colors.hatGray)
             + Text(isSignUp ? "log in" : "sign up").bold()
                .foregroundColor(Theme.Colors.deepBeak))
                .gpText(.small)
                .frame(maxWidth: .infinity)
        }
        .buttonStyle(.plain)
    }

    // MARK: Step 2: the code

    @ViewBuilder private var codeStep: some View {
        Text("enter the code").gpText(.bigMoment).foregroundStyle(Theme.Colors.crayon)
        Text("we sent 6 digits to \(contact).").gpText(.body).foregroundStyle(Theme.Colors.hatGray)

        TextField("······", text: $code)
            .keyboardType(.numberPad)
            .textContentType(.oneTimeCode)
            .focused($focused)
            .font(.system(size: 24, weight: .bold).monospacedDigit())
            .tracking(12)
            .multilineTextAlignment(.center)
            .padding(14)
            .background(RoundedRectangle(cornerRadius: Theme.Layout.rowRadius).fill(Theme.Colors.cream))
            .onChange(of: code) { _, new in
                let digits = String(new.filter(\.isNumber).prefix(6))
                if digits != new { code = digits }
                codeIsWrong = false
            }

        Text(codeIsWrong ? "that code didn't work. try again?" : "test build: any 6 digits work.")
            .gpText(.small)
            .foregroundStyle(codeIsWrong ? Theme.Colors.deepBeak : Theme.Colors.hatGray)

        Spacer()

        Button(isSignUp ? "next" : "log in") {
            Haptics.light()
            checking = true
            Task {
                let ok = await model.verify(code: code)
                checking = false
                guard ok else { codeIsWrong = true; return }
                if isSignUp {
                    step = .profile
                } else {
                    finish { model.logIn(contact: contact) }
                }
            }
        }
        .buttonStyle(.beak)
        .disabled(code.count != 6 || checking)
    }

    // MARK: Step 3 (sign up only): name and username

    @ViewBuilder private var profileStep: some View {
        Text("what should friends call you?").gpText(.bigMoment).foregroundStyle(Theme.Colors.crayon)

        HStack(spacing: 14) {
            // Guess: photo picking comes later; the initial shows until then.
            AvatarView(friend: Friend(id: "me", firstName: firstName.isEmpty ? "?" : firstName, username: username), size: 64)
            Text("photo is optional. your initial shows until you add one.")
                .gpText(.small).foregroundStyle(Theme.Colors.hatGray)
        }

        TextField("first name", text: $firstName)
            .textContentType(.givenName)
            .focused($focused)
            .gpText(.body)
            .padding(14)
            .background(RoundedRectangle(cornerRadius: Theme.Layout.rowRadius).fill(Theme.Colors.cream))

        HStack(spacing: 2) {
            Text("@").foregroundStyle(Theme.Colors.hatGray)
            TextField("username", text: $username)
                .textContentType(.username)
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled()
                .onChange(of: username) { _, new in
                    let cleaned = String(new.lowercased().filter { $0.isLetter || $0.isNumber || $0 == "." || $0 == "_" }.prefix(20))
                    if cleaned != new { username = cleaned }
                }
        }
        .gpText(.body)
        .padding(14)
        .background(RoundedRectangle(cornerRadius: Theme.Layout.rowRadius).fill(Theme.Colors.cream))

        // Guess: uniqueness gets checked by the server once there is one.
        Text("friends add you by username. you can change it later.")
            .gpText(.small).foregroundStyle(Theme.Colors.hatGray)

        Spacer()

        Button("let's eat") {
            let name = firstName.trimmingCharacters(in: .whitespaces)
            finish { model.signUp(firstName: name, username: username, contact: contact) }
        }
        .buttonStyle(.beak)
        .disabled(firstName.trimmingCharacters(in: .whitespaces).isEmpty || !Account.isValidUsername(username))
    }

    private func back() {
        switch step {
        case .contact: dismiss()
        case .code: step = .contact
        case .profile: step = .code
        }
    }
}
