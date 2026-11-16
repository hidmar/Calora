import SwiftUI
import LocalAuthentication
import AuthenticationServices

struct AuthView: View {
    @State private var authManager = AuthManager.shared
    @State private var email = ""
    @State private var password = ""
    @State private var isSignUp = false
    @State private var gradientRotation: Double = 0.0

    var body: some View {
        ZStack {
            // Dynamic Background
            AngularGradient(
                gradient: Gradient(colors: [
                    Color(hex: "0D0D0F"),
                    Color(hex: "00FFD1").opacity(0.2),
                    Color(hex: "0D0D0F"),
                    Color(hex: "1F4E5B").opacity(0.3)
                ]),
                center: .center,
                angle: .degrees(gradientRotation)
            )
            .ignoresSafeArea()
            .onAppear {
                withAnimation(.linear(duration: 15).repeatForever(autoreverses: false)) {
                    gradientRotation = 360.0
                }
            }

            VStack(spacing: 0) {
                Spacer()

                // Logo Area
                VStack(spacing: 12) {
                    Image("CaloraLogo")
                        .resizable()
                        .scaledToFit()
                        .frame(width: 70, height: 70)
                        .shadow(color: Color(hex: "00FFD1").opacity(0.5), radius: 10, x: 0, y: 0)
                    
                    Text("Calora")
                        .font(.system(size: 38, weight: .black, design: .rounded))
                        .foregroundColor(.white)
                        .tracking(1)
                    
                    Text("Elevate Your Wellness")
                        .font(.subheadline)
                        .foregroundColor(Color.white.opacity(0.7))
                }
                .padding(.bottom, 40)

                // Glassmorphic Login Card
                VStack(spacing: 20) {
                    Text("Welcome Back")
                        .font(.title2)
                        .fontWeight(.bold)
                        .foregroundColor(.white)
                    
                    Text("Log in to your account")
                        .font(.footnote)
                        .foregroundColor(Color.white.opacity(0.6))
                        .padding(.bottom, 8)

                    // Frictionless Entry - Apple Sign In
                    Button(action: {
                        authManager.startSignInWithAppleFlow()
                    }) {
                        HStack(spacing: 12) {
                            Image(systemName: "applelogo")
                                .font(.system(size: 18))
                            Text("Continue with Apple")
                                .font(.system(size: 16, weight: .semibold))
                        }
                        .foregroundColor(.white)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 16)
                        .background(
                            LinearGradient(
                                colors: [Color.black.opacity(0.8), Color.black],
                                startPoint: .top,
                                endPoint: .bottom
                            )
                        )
                        .cornerRadius(14)
                        .overlay(
                            RoundedRectangle(cornerRadius: 14)
                                .stroke(Color.white.opacity(0.2), lineWidth: 1)
                        )
                        .shadow(color: Color(hex: "00FFD1").opacity(0.2), radius: 8, x: 0, y: 4)
                    }

                    // Divider
                    HStack {
                        Rectangle().fill(Color.white.opacity(0.2)).frame(height: 1)
                        Text("or with email")
                            .font(.caption)
                            .foregroundColor(Color.white.opacity(0.4))
                        Rectangle().fill(Color.white.opacity(0.2)).frame(height: 1)
                    }
                    .padding(.vertical, 8)

                    // Error
                    if let error = authManager.authError {
                        Text(error)
                            .font(.footnote)
                            .foregroundColor(Color(hex: "FF7A7A"))
                            .multilineTextAlignment(.center)
                    }

                    // Email/Password Forms
                    VStack(spacing: 12) {
                        AuthTextField(
                            placeholder: "Email Address",
                            text: $email,
                            isSecure: false,
                            icon: "envelope",
                            contentType: .username,
                            keyboardType: .emailAddress
                        )

                        AuthTextField(
                            placeholder: "Password",
                            text: $password,
                            isSecure: true,
                            icon: "lock",
                            contentType: isSignUp ? .newPassword : .password
                        )
                        .submitLabel(isSignUp ? .join : .go)
                        .onSubmit {
                            handleEmailAuth()
                        }
                    }

                    HStack {
                        Spacer()
                        Button(action: {}) {
                            Text("Forgot Password?")
                                .font(.caption)
                                .foregroundColor(Color.white.opacity(0.6))
                        }
                    }

                    HStack(spacing: 12) {
                        Button(action: handleEmailAuth) {
                            Text(isSignUp ? "Sign Up" : "Log In")
                                .font(.system(size: 16, weight: .bold))
                                .foregroundColor(.black)
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 16)
                                .background(Color(hex: "00FFD1"))
                                .cornerRadius(14)
                                .shadow(color: Color(hex: "00FFD1").opacity(0.4), radius: 10, x: 0, y: 5)
                        }

                        // Biometrics Button
                        Button(action: authenticateWithBiometrics) {
                            Image(systemName: "faceid")
                                .font(.system(size: 24))
                                .foregroundColor(.white)
                                .frame(width: 52, height: 52)
                                .background(Color.white.opacity(0.1))
                                .cornerRadius(14)
                                .overlay(
                                    RoundedRectangle(cornerRadius: 14)
                                        .stroke(Color.white.opacity(0.2), lineWidth: 1)
                                )
                        }
                    }

                    Button(action: { withAnimation { isSignUp.toggle() } }) {
                        HStack(spacing: 4) {
                            Text(isSignUp ? "Already have an account?" : "Don't have an account?")
                                .foregroundColor(Color.white.opacity(0.6))
                            Text(isSignUp ? "Log In" : "Sign Up")
                                .foregroundColor(Color(hex: "00FFD1"))
                                .fontWeight(.bold)
                        }
                        .font(.footnote)
                    }
                    .padding(.top, 8)
                }
                .padding(28)
                .background(.ultraThinMaterial)
                .environment(\.colorScheme, .dark)
                .cornerRadius(32)
                .overlay(
                    RoundedRectangle(cornerRadius: 32)
                        .stroke(Color.white.opacity(0.15), lineWidth: 1)
                )
                .padding(.horizontal, 20)

                Spacer()
            }

            // Loading overlay
            if authManager.isLoading {
                Color.black.opacity(0.7).ignoresSafeArea()
                ProgressView()
                    .progressViewStyle(CircularProgressViewStyle(tint: Color(hex: "00FFD1")))
                    .scaleEffect(1.5)
            }
        }
        .onAppear {
            autoTriggerBiometrics()
        }
    }

    private func handleEmailAuth() {
        Task {
            if isSignUp {
                await authManager.signUp(email: email, password: password)
            } else {
                await authManager.signIn(email: email, password: password)
            }
        }
    }
    
    private func autoTriggerBiometrics() {
        // Automatically try to prompt FaceID if the user has used it before
        // For demonstration, we just check if it's available.
        let context = LAContext()
        var error: NSError?
        if context.canEvaluatePolicy(.deviceOwnerAuthenticationWithBiometrics, error: &error) {
            // You can optionally auto-trigger here, e.g. authenticateWithBiometrics()
        }
    }

    private func authenticateWithBiometrics() {
        let context = LAContext()
        var error: NSError?
        if context.canEvaluatePolicy(.deviceOwnerAuthenticationWithBiometrics, error: &error) {
            context.evaluatePolicy(.deviceOwnerAuthenticationWithBiometrics, localizedReason: "Log in to Calora") { success, authError in
                DispatchQueue.main.async {
                    if success {
                        // Normally you'd fetch credentials from Keychain here
                        // and call authManager.signIn(email: email, password: password)
                        print("Biometrics successful")
                    } else {
                        if let authError = authError {
                            self.authManager.authError = authError.localizedDescription
                        }
                    }
                }
            }
        } else {
            self.authManager.authError = "Biometrics not available on this device."
        }
    }
}

struct AuthTextField: View {
    let placeholder: String
    @Binding var text: String
    let isSecure: Bool
    let icon: String
    var contentType: UITextContentType? = nil
    var keyboardType: UIKeyboardType = .default

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: icon)
                .foregroundColor(Color.white.opacity(0.5))
                .frame(width: 20)

            Group {
                if isSecure {
                    SecureField(placeholder, text: $text)
                        .textContentType(contentType)
                } else {
                    TextField(placeholder, text: $text)
                        .textContentType(contentType)
                        .keyboardType(keyboardType)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled(true)
                }
            }
            .font(.system(size: 16))
            .foregroundColor(.white)
        }
        .padding(16)
        .background(Color.white.opacity(0.05))
        .cornerRadius(14)
        .overlay(RoundedRectangle(cornerRadius: 14).stroke(Color.white.opacity(0.1), lineWidth: 1))
    }
}
