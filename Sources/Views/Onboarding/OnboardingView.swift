import SwiftUI
import AuthenticationServices

struct OnboardingView: View {
    @State private var state = OnboardingState()
    @AppStorage("hasCompletedOnboarding") private var hasCompletedOnboarding: Bool = false
    
    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()
            
            VStack {
                switch state.currentStep {
                case .signIn:
                    SignInStepView(state: state)
                case .metrics:
                    MetricsStepView(state: state)
                case .goals:
                    GoalsStepView(state: state)
                case .notifications:
                    NotificationsStepView(state: state) {
                        hasCompletedOnboarding = true
                    }
                }
            }
            .animation(.easeInOut, value: state.currentStep)
            .padding()
        }
    }
}

struct SignInStepView: View {
    var state: OnboardingState
    
    var body: some View {
        VStack(spacing: 40) {
            Text("Calora")
                .font(.system(size: 48, weight: .bold, design: .default))
                .foregroundColor(.white)
            
            Text("Your AI food tracking companion.")
                .font(.headline)
                .foregroundColor(.gray)
            
            Spacer()
            
            SignInWithAppleButton(.signIn) { request in
                request.requestedScopes = [.fullName, .email]
            } onCompletion: { result in
                // Mock success for Phase 1
                state.nextStep()
            }
            .signInWithAppleButtonStyle(.white)
            .frame(height: 50)
            .padding(.horizontal)
            
            Spacer()
        }
    }
}

struct MetricsStepView: View {
    @Bindable var state: OnboardingState
    
    var body: some View {
        VStack(spacing: 30) {
            Text("Tell us about yourself")
                .font(.title)
                .bold()
                .foregroundColor(.white)
            
            TextField("Height (cm/in)", text: $state.height)
                .textFieldStyle(.roundedBorder)
                .keyboardType(.decimalPad)
                .padding(.horizontal)
            
            TextField("Weight (kg/lbs)", text: $state.weight)
                .textFieldStyle(.roundedBorder)
                .keyboardType(.decimalPad)
                .padding(.horizontal)
            
            Spacer()
            
            Button(action: {
                state.nextStep()
            }) {
                Text("Continue")
                    .bold()
                    .frame(maxWidth: .infinity)
                    .padding()
                    .background(Color.white)
                    .foregroundColor(.black)
                    .cornerRadius(10)
            }
        }
    }
}

struct GoalsStepView: View {
    @Bindable var state: OnboardingState
    let goals = ["Keto", "Vegan", "Bulking", "Cutting"]
    
    var body: some View {
        VStack(spacing: 30) {
            Text("Select your goal")
                .font(.title)
                .bold()
                .foregroundColor(.white)
            
            ForEach(goals, id: \.self) { goal in
                Button(action: {
                    state.selectedGoal = goal
                }) {
                    Text(goal)
                        .bold()
                        .frame(maxWidth: .infinity)
                        .padding()
                        .background(state.selectedGoal == goal ? Color.white : Color.clear)
                        .foregroundColor(state.selectedGoal == goal ? .black : .white)
                        .overlay(
                            RoundedRectangle(cornerRadius: 10)
                                .stroke(Color.white, lineWidth: 2)
                        )
                        .cornerRadius(10)
                }
            }
            
            Spacer()
            
            Button(action: {
                if state.selectedGoal != nil {
                    state.nextStep()
                }
            }) {
                Text("Continue")
                    .bold()
                    .frame(maxWidth: .infinity)
                    .padding()
                    .background(state.selectedGoal != nil ? Color.white : Color.gray)
                    .foregroundColor(state.selectedGoal != nil ? .black : .white)
                    .cornerRadius(10)
            }
            .disabled(state.selectedGoal == nil)
        }
    }
}

struct NotificationsStepView: View {
    var state: OnboardingState
    var onComplete: () -> Void
    
    var body: some View {
        VStack(spacing: 30) {
            Spacer()
            
            Text("Don't miss a meal")
                .font(.largeTitle)
                .bold()
                .foregroundColor(.white)
            
            Text("Enable notifications to stay on track. We'll remind you to log your food and drink water. People who enable notifications are 3x more likely to reach their goals.")
                .multilineTextAlignment(.center)
                .foregroundColor(.gray)
                .padding(.horizontal)
            
            Spacer()
            
            Button(action: {
                // Mock push notification prompt
                onComplete()
            }) {
                Text("Enable Notifications")
                    .bold()
                    .frame(maxWidth: .infinity)
                    .padding()
                    .background(Color.white)
                    .foregroundColor(.black)
                    .cornerRadius(10)
            }
            
            Button(action: {
                onComplete()
            }) {
                Text("Not now")
                    .foregroundColor(.gray)
            }
            .padding(.bottom)
        }
    }
}

#Preview {
    OnboardingView()
}
