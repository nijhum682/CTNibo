import Foundation
import FirebaseAuth
import FirebaseFirestore

enum AuthServiceError: LocalizedError {
    case invalidUsername
    case usernameTaken
    case invalidCredentials
    case userProfileMissing
    case firebaseError(String)

    var errorDescription: String? {
        switch self {
        case .invalidUsername:
            return "Username must be at least 3 characters and cannot contain '/'."
        case .usernameTaken:
            return "This username is already taken. Please choose another."
        case .invalidCredentials:
            return "Invalid username or password."
        case .userProfileMissing:
            return "User profile could not be loaded."
        case .firebaseError(let message):
            return message
        }
    }
}

final class AuthenticationService {
    static let shared = AuthenticationService()
    private let firebase = FirebaseService.shared

    private init() {}

    var currentFirebaseUser: FirebaseAuth.User? {
        firebase.auth.currentUser
    }

    func signUp(
        fullName: String,
        username: String,
        rollNumber: String,
        role: UserRole,
        batch: Batch,
        email: String,
        password: String
    ) async throws -> AppUser {
        let trimmedFullName = fullName.trimmingCharacters(in: .whitespacesAndNewlines)
        let trimmedUsername = username.trimmingCharacters(in: .whitespacesAndNewlines)
        let trimmedRollNumber = rollNumber.trimmingCharacters(in: .whitespacesAndNewlines)
        let trimmedEmail = email.trimmingCharacters(in: .whitespacesAndNewlines)
        let usernameKey = trimmedUsername.lowercased()

        guard trimmedUsername.count >= 3,
              !usernameKey.contains("/"),
              usernameKey != ".",
              usernameKey != ".." else {
            throw AuthServiceError.invalidUsername
        }

        // 1. Check username uniqueness directly in Firestore
        let usernameRef = firebase.db.collection("usernames").document(usernameKey)
        let existingUsernameSnap = try await usernameRef.getDocument()
        if existingUsernameSnap.exists {
            throw AuthServiceError.usernameTaken
        }

        // 2. Create Firebase Authentication account
        let authResult = try await firebase.auth.createUser(withEmail: trimmedEmail, password: password)
        let uid = authResult.user.uid
        let userRef = firebase.db.collection("users").document(uid)

        // 3. Atomically claim username and create user profile in Firestore
        do {
            _ = try await firebase.db.runTransaction { transaction, errorPointer in
                do {
                    let usernameSnap = try transaction.getDocument(usernameRef)
                    if usernameSnap.exists {
                        errorPointer?.pointee = NSError(
                            domain: "CTNiboAuth",
                            code: 409,
                            userInfo: [NSLocalizedDescriptionKey: AuthServiceError.usernameTaken.localizedDescription]
                        )
                        return nil
                    }

                    let userSnap = try transaction.getDocument(userRef)
                    if userSnap.exists {
                        errorPointer?.pointee = NSError(
                            domain: "CTNiboAuth",
                            code: 409,
                            userInfo: [NSLocalizedDescriptionKey: "User profile already exists."]
                        )
                        return nil
                    }
                } catch let fetchError as NSError {
                    errorPointer?.pointee = fetchError
                    return nil
                }

                let now = Timestamp(date: Date())
                transaction.setData([
                    "usernameKey": usernameKey,
                    "uid": uid,
                    "email": trimmedEmail,
                    "createdAt": now
                ], forDocument: usernameRef)

                transaction.setData([
                    "uid": uid,
                    "fullName": trimmedFullName,
                    "username": trimmedUsername,
                    "rollNumber": trimmedRollNumber,
                    "email": trimmedEmail,
                    "role": role.rawValue,
                    "batch": batch.rawValue,
                    "createdAt": now
                ], forDocument: userRef)

                return true
            }
        } catch {
            // Roll back auth user if profile/username registration failed
            try? await authResult.user.delete()
            throw error
        }

        return try await fetchUserProfile(uid: uid)
    }

    func signIn(username: String, password: String) async throws -> AppUser {
        let trimmedUsername = username.trimmingCharacters(in: .whitespacesAndNewlines)
        let usernameKey = trimmedUsername.lowercased()

        guard !usernameKey.isEmpty,
              !usernameKey.contains("/"),
              usernameKey != ".",
              usernameKey != ".." else {
            throw AuthServiceError.invalidCredentials
        }

        // 1. Resolve username -> email directly from Firestore
        let snapshot = try await firebase.db
            .collection("usernames")
            .document(usernameKey)
            .getDocument()

        guard snapshot.exists,
              let resolvedEmail = snapshot.data()?["email"] as? String,
              !resolvedEmail.isEmpty else {
            throw AuthServiceError.invalidCredentials
        }

        // 2. Sign in through Firebase Authentication
        let authResult = try await firebase.auth.signIn(withEmail: resolvedEmail, password: password)
        return try await fetchUserProfile(uid: authResult.user.uid)
    }

    func fetchUserProfile(uid: String) async throws -> AppUser {
        let snapshot = try await firebase.db.collection("users").document(uid).getDocument()
        guard let user = try? snapshot.data(as: AppUser.self) else {
            throw AuthServiceError.userProfileMissing
        }
        return user
    }

    func signOut() throws {
        try firebase.auth.signOut()
    }
}
