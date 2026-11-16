import Foundation
import Supabase
@preconcurrency import AuthenticationServices
import CryptoKit
import SafariServices

@Observable
final class AuthManager: NSObject, @unchecked Sendable {
    static let shared = AuthManager()
    
    var currentUser: User?
    var isCheckingSession = true
    var isLoading = false
    var authError: String?
    
    private var currentNonce: String?
    
    override private init() {
        super.init()
        
        // Continuously listen to Supabase auth events (token refresh, session recovery, sign-in, sign-out)
        Task {
            for await (event, session) in SupabaseManager.shared.client.auth.authStateChanges {
                await MainActor.run {
                    if let user = session?.user {
                        self.currentUser = user
                        self.isCheckingSession = false
                    } else if event == .signedOut {
                        self.currentUser = nil
                        self.isCheckingSession = false
                    }
                }
            }
        }
        
        Task {
            await checkSession()
        }
    }
    
    func checkSession() async {
        do {
            let session = try await SupabaseManager.shared.client.auth.session
            await MainActor.run {
                self.currentUser = session.user
                self.isCheckingSession = false
            }
            
            // Background load profile and logs without delaying app entry
            Task.detached {
                await SupabaseManager.shared.fetchProfile()
                await SupabaseManager.shared.fetchLogs()
                await SupabaseManager.shared.syncPendingLogs()
            }
        } catch {
            print("[AuthManager] Session restoration: \(error)")
            if let currentSession = SupabaseManager.shared.client.auth.currentSession {
                await MainActor.run {
                    self.currentUser = currentSession.user
                    self.isCheckingSession = false
                }
            } else {
                await MainActor.run {
                    self.currentUser = nil
                    self.isCheckingSession = false
                }
            }
        }
    }
    
    func signOut() async {
        do {
            try await SupabaseManager.shared.client.auth.signOut()
            await MainActor.run {
                self.currentUser = nil
                self.isCheckingSession = false
                SupabaseManager.shared.savedLogs.removeAll()
            }
        } catch {
            print("Sign out error: \(error.localizedDescription)")
            await MainActor.run {
                self.currentUser = nil
                self.isCheckingSession = false
                SupabaseManager.shared.savedLogs.removeAll()
            }
        }
    }
    
    // MARK: - Email / Password
    
    func signUp(email: String, password: String) async {
        await MainActor.run { isLoading = true; authError = nil }
        do {
            let authResponse = try await SupabaseManager.shared.client.auth.signUp(email: email, password: password)
            await MainActor.run {
                self.currentUser = authResponse.user
                self.isLoading = false
                self.isCheckingSession = false
            }
            Task.detached {
                await SupabaseManager.shared.fetchProfile()
                await SupabaseManager.shared.syncPendingLogs()
            }
        } catch {
            await MainActor.run {
                self.authError = error.localizedDescription
                self.isLoading = false
            }
        }
    }
    
    func signIn(email: String, password: String) async {
        await MainActor.run { isLoading = true; authError = nil }
        do {
            let authResponse = try await SupabaseManager.shared.client.auth.signIn(email: email, password: password)
            await MainActor.run {
                self.currentUser = authResponse.user
                self.isLoading = false
                self.isCheckingSession = false
            }
            Task.detached {
                await SupabaseManager.shared.fetchProfile()
                await SupabaseManager.shared.fetchLogs()
                await SupabaseManager.shared.syncPendingLogs()
            }
        } catch {
            await MainActor.run {
                self.authError = error.localizedDescription
                self.isLoading = false
            }
        }
    }
    
    // MARK: - Sign in with Apple
    
    func startSignInWithAppleFlow() {
        let nonce = randomNonceString()
        currentNonce = nonce
        let appleIDProvider = ASAuthorizationAppleIDProvider()
        let request = appleIDProvider.createRequest()
        request.requestedScopes = [.fullName, .email]
        request.nonce = sha256(nonce)
        
        let authorizationController = ASAuthorizationController(authorizationRequests: [request])
        authorizationController.delegate = self
        authorizationController.presentationContextProvider = self
        authorizationController.performRequests()
    }
    
    private func randomNonceString(length: Int = 32) -> String {
        precondition(length > 0)
        let charset: [Character] =
            Array("0123456789ABCDEFGHIJKLMNOPQRSTUVXYZabcdefghijklmnopqrstuvwxyz-._")
        var result = ""
        var remainingLength = length
        
        while remainingLength > 0 {
            let randoms: [UInt8] = (0..<16).map { _ in
                var random: UInt8 = 0
                let errorCode = SecRandomCopyBytes(kSecRandomDefault, 1, &random)
                if errorCode != errSecSuccess {
                    fatalError("Unable to generate nonce. SecRandomCopyBytes failed with OSStatus \(errorCode)")
                }
                return random
            }
            
            randoms.forEach { random in
                if remainingLength == 0 { return }
                
                if random < charset.count {
                    result.append(charset[Int(random)])
                    remainingLength -= 1
                }
            }
        }
        
        return result
    }
    
    private func sha256(_ input: String) -> String {
        let inputData = Data(input.utf8)
        let hashedData = SHA256.hash(data: inputData)
        let hashString = hashedData.compactMap {
            String(format: "%02x", $0)
        }.joined()
        return hashString
    }
}

extension AuthManager: ASAuthorizationControllerDelegate {
    func authorizationController(controller: ASAuthorizationController, didCompleteWithAuthorization authorization: ASAuthorization) {
        if let appleIDCredential = authorization.credential as? ASAuthorizationAppleIDCredential {
            guard let nonce = currentNonce else {
                fatalError("Invalid state: A login callback was received, but no login request was sent.")
            }
            guard let appleIDToken = appleIDCredential.identityToken else {
                print("Unable to fetch identity token")
                return
            }
            guard let idTokenString = String(data: appleIDToken, encoding: .utf8) else {
                print("Unable to serialize token string from data: \(appleIDToken.debugDescription)")
                return
            }
            
            Task {
                await MainActor.run { isLoading = true }
                do {
                    let session = try await SupabaseManager.shared.client.auth.signInWithIdToken(
                        credentials: .init(provider: .apple, idToken: idTokenString, nonce: nonce)
                    )
                    await MainActor.run {
                        self.currentUser = session.user
                        self.isLoading = false
                        self.isCheckingSession = false
                    }
                    Task.detached {
                        await SupabaseManager.shared.fetchProfile()
                        await SupabaseManager.shared.fetchLogs()
                        await SupabaseManager.shared.syncPendingLogs()
                    }
                } catch {
                    await MainActor.run {
                        self.authError = error.localizedDescription
                        self.isLoading = false
                    }
                }
            }
        }
    }
    
    func authorizationController(controller: ASAuthorizationController, didCompleteWithError error: Error) {
        print("Sign in with Apple errored: \(error)")
    }
}

extension AuthManager: ASAuthorizationControllerPresentationContextProviding {
    func presentationAnchor(for controller: ASAuthorizationController) -> ASPresentationAnchor {
        return UIApplication.shared.connectedScenes
            .compactMap { $0 as? UIWindowScene }
            .flatMap { $0.windows }
            .first { $0.isKeyWindow } ?? UIWindow()
    }
}

// MARK: - WebAuth for Google
extension AuthManager: ASWebAuthenticationPresentationContextProviding {
    func presentationAnchor(for session: ASWebAuthenticationSession) -> ASPresentationAnchor {
        return UIApplication.shared.connectedScenes
            .compactMap { $0 as? UIWindowScene }
            .flatMap { $0.windows }
            .first { $0.isKeyWindow } ?? UIWindow()
    }
    
    func signInWithGoogle() async {
        await MainActor.run { isLoading = true; authError = nil }
        
        do {
            let url = try SupabaseManager.shared.client.auth.getOAuthSignInURL(
                provider: .google,
                redirectTo: URL(string: "calora://login-callback")
            )
            
            await MainActor.run {
                let webAuthSession = ASWebAuthenticationSession(
                    url: url,
                    callbackURLScheme: "calora"
                ) { callbackURL, error in
                    guard error == nil, let callbackURL = callbackURL else {
                        Task { @MainActor in
                            self.authError = error?.localizedDescription ?? "Login cancelled"
                            self.isLoading = false
                        }
                        return
                    }
                    
                    Task {
                        do {
                            try await SupabaseManager.shared.handleAuthCallback(url: callbackURL)
                            let session = try await SupabaseManager.shared.client.auth.session
                            await MainActor.run {
                                self.currentUser = session.user
                                self.isLoading = false
                                self.isCheckingSession = false
                            }
                            Task.detached {
                                await SupabaseManager.shared.fetchProfile()
                                await SupabaseManager.shared.fetchLogs()
                                await SupabaseManager.shared.syncPendingLogs()
                            }
                        } catch {
                            await MainActor.run {
                                self.authError = error.localizedDescription
                                self.isLoading = false
                            }
                        }
                    }
                }
                
                webAuthSession.presentationContextProvider = self
                webAuthSession.prefersEphemeralWebBrowserSession = false
                webAuthSession.start()
            }
            
        } catch {
            await MainActor.run {
                self.authError = error.localizedDescription
                self.isLoading = false
            }
        }
    }
}
