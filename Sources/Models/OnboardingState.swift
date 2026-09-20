import Foundation
import Observation

@Observable
class OnboardingState {
    enum Step: Int, CaseIterable {
        case signIn = 0
        case metrics = 1
        case goals = 2
        case notifications = 3
    }
    
    var currentStep: Step = .signIn
    var height: String = ""
    var weight: String = ""
    var selectedGoal: String? = nil
    
    func nextStep() {
        if let next = Step(rawValue: currentStep.rawValue + 1) {
            currentStep = next
        }
    }
}
