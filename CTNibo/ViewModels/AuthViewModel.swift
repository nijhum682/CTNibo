import Foundation
import FirebaseAuth

@MainActor
final class AuthViewModel: ObservableObject {
    @Published var currentUser: AppUser?
    @Published var isAuthenticated = false
    @Published var isCheckingSession = true
    @Published var isLoading = false
    @Published var errorMessage: String?
    @Published var successMessage: String?

    private let authService = AuthenticationService.shared
    private var authStateHandle: AuthStateDidChangeListenerHandle?

    init() {
        listenToAuthState()
    }

    deinit {
        if let handle = authStateHandle {
            Auth.auth().removeStateDidChangeListener(handle)
        }
    }

    private func listenToAuthState() {
        authStateHandle = Auth.auth().addStateDidChangeListener { [weak self] _, firebaseUser in
            guard let self else { return }
            Task { @MainActor in
                if let firebaseUser {
                    do {
                        let profile = try await self.authService.fetchUserProfile(uid: firebaseUser.uid)
                        self.currentUser = profile
                        self.isAuthenticated = true
                    } catch {
                        self.currentUser = nil
                        self.isAuthenticated = false
                    }
                } else {
                    self.currentUser = nil
                    self.isAuthenticated = false
                }
                self.isCheckingSession = false
            }
        }
    }

    func signUp(
        fullName: String,
        username: String,
        rollNumber: String,
        role: UserRole,
        batch: Batch,
        email: String,
        password: String
    ) async {
        clearMessages()

        guard !fullName.trimmingCharacters(in: .whitespaces).isEmpty,
              !username.trimmingCharacters(in: .whitespaces).isEmpty,
              !rollNumber.trimmingCharacters(in: .whitespaces).isEmpty,
              !email.trimmingCharacters(in: .whitespaces).isEmpty,
              !password.isEmpty else {
            errorMessage = "Please fill in all required fields."
            return
        }

        guard Self.isValidEmail(email) else {
            errorMessage = "Please enter a valid email address."
            return
        }

        guard password.count >= 6 else {
            errorMessage = "Password must be at least 6 characters long."
            return
        }

        isLoading = true
        defer { isLoading = false }

        do {
            let user = try await authService.signUp(
                fullName: fullName,
                username: username,
                rollNumber: rollNumber,
                role: role,
                batch: batch,
                email: email,
                password: password
            )
            currentUser = user
            isAuthenticated = true
            successMessage = "Account created successfully! Welcome to CTNibo."
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    func signIn(username: String, password: String) async {
        clearMessages()

        guard !username.trimmingCharacters(in: .whitespaces).isEmpty,
              !password.isEmpty else {
            errorMessage = "Please enter both username and password."
            return
        }

        isLoading = true
        defer { isLoading = false }

        do {
            let user = try await authService.signIn(username: username, password: password)
            currentUser = user
            isAuthenticated = true
        } catch {
            errorMessage = "Invalid username or password."
        }
    }

    func signOut() {
        clearMessages()
        do {
            try authService.signOut()
            currentUser = nil
            isAuthenticated = false
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    func clearMessages() {
        errorMessage = nil
        successMessage = nil
    }

    static func isValidEmail(_ email: String) -> Bool {
        let pattern = #"^[A-Z0-9a-z._%+-]+@[A-Za-z0-9.-]+\.[A-Za-z]{2,}$"#
        return email.range(of: pattern, options: .regularExpression) != nil
    }
}
