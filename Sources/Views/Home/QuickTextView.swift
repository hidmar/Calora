import SwiftUI

struct QuickTextView: View {
    @Environment(\.dismiss) var dismiss
    @State private var text = ""
    @State private var aiManager = AIManager.shared
    @State private var showResults = false
    @FocusState private var isFocused: Bool
    @AppStorage("freeScans") private var freeScans: Int = 3
    @AppStorage("hasLifetimePremium") private var hasLifetimePremium: Bool = false
    @State private var showPaywall = false
    
    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()
            
            VStack(spacing: 0) {
                // Header Bar
                HStack {
                    Button(action: {
                        isFocused = false
                        dismiss()
                    }) {
                        Image(systemName: "xmark")
                            .font(.system(size: 16, weight: .bold))
                            .foregroundColor(.white)
                            .frame(width: 44, height: 44)
                            .background(.ultraThinMaterial)
                            .clipShape(Circle())
                    }
                    
                    Spacer()
                    
                    Text("Quick Text")
                        .font(.system(size: 17, weight: .bold))
                        .foregroundColor(.white)
                    
                    Spacer()
                    
                    Button(action: submitText) {
                        Text("Analyze")
                            .font(.system(size: 15, weight: .bold))
                            .foregroundColor(text.trimmingCharacters(in: .whitespaces).isEmpty ? Color.white.opacity(0.3) : .black)
                            .padding(.horizontal, 16)
                            .padding(.vertical, 8)
                            .background(text.trimmingCharacters(in: .whitespaces).isEmpty ? Color.white.opacity(0.1) : Color.white)
                            .clipShape(Capsule())
                    }
                    .disabled(text.trimmingCharacters(in: .whitespaces).isEmpty || aiManager.isAnalyzing)
                }
                .padding(.horizontal, 20)
                .padding(.top, 16)
                .padding(.bottom, 24)
                
                // Text Input Area
                VStack(alignment: .leading, spacing: 14) {
                    Text("Describe what you ate:")
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundColor(Color.white.opacity(0.6))
                        .padding(.horizontal, 4)
                    
                    ZStack(alignment: .topLeading) {
                        if text.isEmpty {
                            Text("E.g., 2 scrambled eggs, sourdough toast with butter, and an iced black coffee")
                                .font(.system(size: 16))
                                .foregroundColor(Color.white.opacity(0.3))
                                .padding(.horizontal, 16)
                                .padding(.vertical, 16)
                        }
                        
                        TextEditor(text: $text)
                            .focused($isFocused)
                            .font(.system(size: 16))
                            .foregroundColor(.white)
                            .scrollContentBackground(.hidden)
                            .padding(12)
                            .frame(minHeight: 140)
                    }
                    .background(Color(hex: "1A1A1E"))
                    .cornerRadius(18)
                    .overlay(
                        RoundedRectangle(cornerRadius: 18)
                            .stroke(isFocused ? Color(hex: "00FFD1").opacity(0.6) : Color.white.opacity(0.1), lineWidth: 1.5)
                    )
                }
                .padding(.horizontal, 20)
                
                Spacer()
            }
            
            if aiManager.isAnalyzing {
                ZStack {
                    Color.black.opacity(0.8).ignoresSafeArea()
                    PulsingLogoView(text: "Analyzing Text...")
                }
                .transition(.opacity)
            }
        }
        .onAppear {
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) {
                isFocused = true
            }
        }
        .sheet(isPresented: $showResults, onDismiss: { dismiss() }) {
            if let result = aiManager.currentResult {
                ResultsView(foodLog: result)
            } else if let error = aiManager.analysisError {
                VStack {
                    Text("Analysis Error").font(.headline)
                    Text(error).foregroundColor(.red)
                }.padding()
            }
        }
        .sheet(isPresented: $showPaywall) {
            PaywallMockView()
        }
        .onChange(of: aiManager.isAnalyzing) { _, isAnalyzing in
            if !isAnalyzing && (aiManager.currentResult != nil || aiManager.analysisError != nil) {
                showResults = true
            }
        }
    }
    
    private func submitText() {
        guard !text.trimmingCharacters(in: .whitespaces).isEmpty else { return }
        HapticManager.shared.confirm()
        if hasLifetimePremium || freeScans > 0 {
            if !hasLifetimePremium { freeScans -= 1 }
            isFocused = false
            Task {
                await aiManager.analyzeText(text)
            }
        } else {
            showPaywall = true
            SuperwallManager.shared.showPaywall()
        }
    }
}
