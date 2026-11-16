import Foundation
import HealthKit

@Observable
class HealthKitManager {
    static let shared = HealthKitManager()
    private let healthStore = HKHealthStore()

    var isAuthorized = false
    var activeEnergyBurnedToday: Double = 0.0
    var stepCountToday: Double = 0.0

    // MARK: - Observer queries (kept alive for background delivery)
    private var energyObserverQuery: HKObserverQuery?
    private var stepObserverQuery: HKObserverQuery?
    
    func requestAuthorization() async throws {
        guard HKHealthStore.isHealthDataAvailable() else {
            throw NSError(domain: "HealthKitManager", code: 1, userInfo: [NSLocalizedDescriptionKey: "HealthKit is not available on this device."])
        }
        
        let dietaryEnergyConsumed = HKObjectType.quantityType(forIdentifier: .dietaryEnergyConsumed)!
        let activeEnergyBurned = HKObjectType.quantityType(forIdentifier: .activeEnergyBurned)!
        let stepCount = HKObjectType.quantityType(forIdentifier: .stepCount)!
        
        let typesToShare: Set = [dietaryEnergyConsumed]
        let typesToRead: Set = [activeEnergyBurned, stepCount]
        
        try await healthStore.requestAuthorization(toShare: typesToShare, read: typesToRead)

        DispatchQueue.main.async {
            self.isAuthorized = true
        }

        await refreshTodayActivity()
        startObservers()
    }

    // MARK: - Live HKObserverQuery

    /// Registers persistent observer queries so the app gets notified
    /// whenever HealthKit records new active energy or step data —
    /// e.g. immediately after the user closes a workout ring.
    private func startObservers() {
        guard HKHealthStore.isHealthDataAvailable() else { return }

        // Active Energy
        if let energyType = HKObjectType.quantityType(forIdentifier: .activeEnergyBurned) {
            if let existing = energyObserverQuery { healthStore.stop(existing) } // tear down any existing query
            let q = HKObserverQuery(sampleType: energyType, predicate: nil) { [weak self] _, _, error in
                guard error == nil else { return }
                Task { await self?.refreshTodayActivity() }
            }
            healthStore.execute(q)
            energyObserverQuery = q

            // Enable background delivery so updates arrive even when app is backgrounded
            healthStore.enableBackgroundDelivery(for: energyType, frequency: .immediate) { _, _ in }
        }

        // Step Count
        if let stepType = HKObjectType.quantityType(forIdentifier: .stepCount) {
            if let existing = stepObserverQuery { healthStore.stop(existing) }
            let q = HKObserverQuery(sampleType: stepType, predicate: nil) { [weak self] _, _, error in
                guard error == nil else { return }
                Task { await self?.refreshTodayActivity() }
            }
            healthStore.execute(q)
            stepObserverQuery = q

            healthStore.enableBackgroundDelivery(for: stepType, frequency: .immediate) { _, _ in }
        }
    }
    
    func refreshTodayActivity() async {
        let calories = await fetchTodayActiveEnergy()
        let steps = await fetchTodayStepCount()
        
        DispatchQueue.main.async {
            self.activeEnergyBurnedToday = calories
            self.stepCountToday = steps
        }
    }
    
    func fetchTodayActiveEnergy() async -> Double {
        guard let energyType = HKQuantityType.quantityType(forIdentifier: .activeEnergyBurned) else { return 0 }
        let now = Date()
        let startOfDay = Calendar.current.startOfDay(for: now)
        let predicate = HKQuery.predicateForSamples(withStart: startOfDay, end: now, options: .strictStartDate)
        
        return await withCheckedContinuation { continuation in
            let query = HKStatisticsQuery(quantityType: energyType, quantitySamplePredicate: predicate, options: .cumulativeSum) { _, statistics, _ in
                let total = statistics?.sumQuantity()?.doubleValue(for: .kilocalorie()) ?? 0.0
                continuation.resume(returning: total)
            }
            healthStore.execute(query)
        }
    }
    
    func fetchTodayStepCount() async -> Double {
        guard let stepType = HKQuantityType.quantityType(forIdentifier: .stepCount) else { return 0 }
        let now = Date()
        let startOfDay = Calendar.current.startOfDay(for: now)
        let predicate = HKQuery.predicateForSamples(withStart: startOfDay, end: now, options: .strictStartDate)
        
        return await withCheckedContinuation { continuation in
            let query = HKStatisticsQuery(quantityType: stepType, quantitySamplePredicate: predicate, options: .cumulativeSum) { _, statistics, _ in
                let total = statistics?.sumQuantity()?.doubleValue(for: .count()) ?? 0.0
                continuation.resume(returning: total)
            }
            healthStore.execute(query)
        }
    }
    
    func writeCalories(_ calories: Double, date: Date = Date()) async throws {
        guard isAuthorized else { return }
        
        let dietaryEnergyConsumed = HKObjectType.quantityType(forIdentifier: .dietaryEnergyConsumed)!
        let quantity = HKQuantity(unit: HKUnit.kilocalorie(), doubleValue: calories)
        let sample = HKQuantitySample(type: dietaryEnergyConsumed, quantity: quantity, start: date, end: date)
        
        try await healthStore.save(sample)
    }
}

