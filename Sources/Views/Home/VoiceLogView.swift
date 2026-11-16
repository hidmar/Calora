import SwiftUI
import Speech
import AVFoundation

struct VoiceLogView: View {
    @Environment(\.dismiss) var dismiss
    @State private var isRecording = false
    @State private var transcribedText = ""
    @State private var aiManager = AIManager.shared
    @State private var showResults = false
    @AppStorage("freeScans") private var freeScans: Int = 3
    @AppStorage("hasLifetimePremium") private var hasLifetimePremium: Bool = false
    @State private var showPaywall = false
    
    // Speech Recognition
    private let speechRecognizer = SFSpeechRecognizer(locale: Locale(identifier: "en-US"))
    @State private var recognitionRequest: SFSpeechAudioBufferRecognitionRequest?
    @State private var recognitionTask: SFSpeechRecognitionTask?
    private let audioEngine = AVAudioEngine()
    
    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()
            
            VStack(spacing: 0) {
                // Header Bar
                HStack {
                    Button(action: {
                        if isRecording { stopRecording() }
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
                    
                    Text("Voice Log")
                        .font(.system(size: 17, weight: .bold))
                        .foregroundColor(.white)
                    
                    Spacer()
                    
                    // Balance Spacer
                    Color.clear
                        .frame(width: 44, height: 44)
                }
                .padding(.horizontal, 20)
                .padding(.top, 16)
                
                Spacer()
                
                // Transcribed Text Display
                VStack(spacing: 12) {
                    Text(transcribedText.isEmpty ? (isRecording ? "Listening..." : "Tap the mic and describe your meal") : transcribedText)
                        .font(.system(size: 24, weight: .semibold))
                        .foregroundColor(transcribedText.isEmpty ? Color.white.opacity(0.4) : .white)
                        .multilineTextAlignment(.center)
                        .padding(.horizontal, 32)
                        .animation(.spring(response: 0.3), value: transcribedText)
                    
                    if isRecording {
                        HStack(spacing: 6) {
                            Circle().fill(Color(hex: "FF3B30")).frame(width: 8, height: 8)
                            Text("RECORDING")
                                .font(.system(size: 11, weight: .heavy))
                                .foregroundColor(Color(hex: "FF3B30"))
                                .tracking(1.5)
                        }
                        .padding(.top, 4)
                    }
                }
                
                Spacer()
                
                // Mic Button with Animated Ripple
                VStack(spacing: 24) {
                    Button(action: toggleRecording) {
                        ZStack {
                            if isRecording {
                                Circle()
                                    .fill(Color(hex: "00FFD1").opacity(0.15))
                                    .frame(width: 130, height: 130)
                                    .scaleEffect(1.2)
                                    .animation(.easeInOut(duration: 0.9).repeatForever(autoreverses: true), value: isRecording)
                            }
                            
                            Circle()
                                .fill(isRecording ? Color(hex: "00FFD1") : Color.white.opacity(0.12))
                                .frame(width: 90, height: 90)
                                .shadow(color: isRecording ? Color(hex: "00FFD1").opacity(0.5) : .clear, radius: 16)
                            
                            Image(systemName: isRecording ? "stop.fill" : "mic.fill")
                                .font(.system(size: 34, weight: .semibold))
                                .foregroundColor(isRecording ? .black : .white)
                        }
                    }
                    .disabled(aiManager.isAnalyzing)
                    
                    if !transcribedText.isEmpty && !isRecording {
                        Button(action: analyzeTranscription) {
                            HStack(spacing: 8) {
                                Image(systemName: "sparkles")
                                    .font(.system(size: 15, weight: .bold))
                                Text("Analyze with AI")
                                    .font(.system(size: 16, weight: .bold))
                            }
                            .foregroundColor(.black)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 16)
                            .background(Color.white)
                            .cornerRadius(30)
                        }
                        .padding(.horizontal, 40)
                        .transition(.scale.combined(with: .opacity))
                    }
                }
                .padding(.bottom, 48)
            }
            
            if aiManager.isAnalyzing {
                ZStack {
                    Color.black.opacity(0.8).ignoresSafeArea()
                    PulsingLogoView(text: "Analyzing Voice Log...")
                }
                .transition(.opacity)
            }
        }
        .onAppear {
            SFSpeechRecognizer.requestAuthorization { _ in }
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
    
    private func toggleRecording() {
        HapticManager.shared.action()
        if isRecording {
            stopRecording()
        } else {
            startRecording()
        }
    }
    
    private func startRecording() {
        if recognitionTask != nil {
            recognitionTask?.cancel()
            recognitionTask = nil
        }
        
        let audioSession = AVAudioSession.sharedInstance()
        try? audioSession.setCategory(.record, mode: .measurement, options: .duckOthers)
        try? audioSession.setActive(true, options: .notifyOthersOnDeactivation)
        
        #if targetEnvironment(simulator)
        isRecording = true
        transcribedText = "I ate 2 eggs, 2 bacon, 1 toast with butter and one tomato"
        #else
        let inputNode = audioEngine.inputNode
        recognitionRequest = SFSpeechAudioBufferRecognitionRequest()
        guard let recognitionRequest = recognitionRequest else { return }
        
        recognitionRequest.shouldReportPartialResults = true
        
        recognitionTask = speechRecognizer?.recognitionTask(with: recognitionRequest) { result, error in
            var isFinal = false
            if let result = result {
                self.transcribedText = result.bestTranscription.formattedString
                isFinal = result.isFinal
            }
            
            if error != nil || isFinal {
                self.audioEngine.stop()
                inputNode.removeTap(onBus: 0)
                self.recognitionRequest = nil
                self.recognitionTask = nil
                self.isRecording = false
            }
        }
        
        let recordingFormat = inputNode.outputFormat(forBus: 0)
        inputNode.installTap(onBus: 0, bufferSize: 1024, format: recordingFormat) { (buffer, when) in
            self.recognitionRequest?.append(buffer)
        }
        
        audioEngine.prepare()
        try? audioEngine.start()
        isRecording = true
        transcribedText = ""
        #endif
    }
    
    private func stopRecording() {
        audioEngine.stop()
        recognitionRequest?.endAudio()
        isRecording = false
    }
    
    private func analyzeTranscription() {
        guard !transcribedText.isEmpty else { return }
        HapticManager.shared.confirm()
        if hasLifetimePremium || freeScans > 0 {
            if !hasLifetimePremium { freeScans -= 1 }
            Task {
                await aiManager.analyzeText(transcribedText)
            }
        } else {
            showPaywall = true
            SuperwallManager.shared.showPaywall()
        }
    }
}
