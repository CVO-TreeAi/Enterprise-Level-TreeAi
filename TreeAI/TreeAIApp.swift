//
//  TreeAIApp.swift
//  TreeAI
//
//  Created by AiNMacM2Pro on 6/17/25.
//

import SwiftUI
import CoreData
import Combine
import UserNotifications
import UIKit

@main
struct TreeAIApp: App {
    let persistenceController = PersistenceController.shared
    @ObservedObject var fieldManager = FieldIntelligenceManager.shared

    var body: some Scene {
        WindowGroup {
            RootView()
                .environment(\.managedObjectContext, persistenceController.container.viewContext)
                .onAppear {
                    setupBackgroundTracking()
                    #if DEBUG
                    // Enable performance monitoring in debug builds only
                    PerformanceMonitor.shared.isMonitoring = true
                    print("🚀 TreeAI Local App Started")
                    debugCoreDataState()
                    #endif
                }
                .onReceive(NotificationCenter.default.publisher(for: UIApplication.willResignActiveNotification)) { _ in
                    // Save when app becomes inactive
                    print("📱 App will resign active - saving Core Data")
                    persistenceController.save()
                }
                .onReceive(NotificationCenter.default.publisher(for: UIApplication.didEnterBackgroundNotification)) { _ in
                    // Save when app enters background
                    print("📱 App entered background - saving Core Data")
                    persistenceController.save()
                }
                .onReceive(NotificationCenter.default.publisher(for: UIApplication.willTerminateNotification)) { _ in
                    // Save when app will terminate
                    print("📱 App will terminate - saving Core Data")
                    persistenceController.save()
                }
        }
    }
    
    // MARK: - Background Time Tracking Setup
    
    private func setupBackgroundTracking() {
        Task {
            await requestNotificationPermissions()
            await requestBackgroundAppRefresh()
        }
    }
    
    @MainActor
    private func requestNotificationPermissions() async {
        let center = UNUserNotificationCenter.current()
        
        do {
            let granted = try await center.requestAuthorization(options: [.alert, .sound, .badge])
            if granted {
                print("✅ Notification permissions granted")
            } else {
                print("⚠️ Notification permissions denied")
            }
        } catch {
            print("❌ Error requesting notification permissions: \(error)")
        }
    }
    
    @MainActor
    private func requestBackgroundAppRefresh() async {
        let appRefreshStatus = UIApplication.shared.backgroundRefreshStatus
        
        switch appRefreshStatus {
        case .available:
            print("✅ Background app refresh is available")
        case .denied:
            print("⚠️ Background app refresh is denied - time tracking accuracy may be affected")
            // Show user guidance to enable in Settings
        case .restricted:
            print("⚠️ Background app refresh is restricted")
        @unknown default:
            print("⚠️ Unknown background refresh status")
        }
    }
    
    private func debugCoreDataState() {
        let context = persistenceController.container.viewContext
        
        print("🔍 === CORE DATA STATE DEBUG ===")
        print("📁 Store URL: \(persistenceController.container.persistentStoreDescriptions.first?.url?.path ?? "Unknown")")
        
        // Check projects
        let projectRequest = NSFetchRequest<Project>(entityName: "Project")
        do {
            let projects = try context.fetch(projectRequest)
            print("📊 Found \(projects.count) projects in database:")
            if projects.isEmpty {
                print("  ⚠️ NO PROJECTS FOUND - Database may be empty or reset")
            } else {
                for project in projects {
                    print("  - \(project.name) (\(project.projectNumber)) - \(project.projectPhase)")
                    print("    Created: \(project.safeCreatedAt.description)")
                    print("    Contract: $\(project.contractAmount)")
                }
            }
        } catch {
            print("🔥 Error fetching projects: \(error)")
        }
        
        // Check customers
        let customerRequest = NSFetchRequest<Customer>(entityName: "Customer")
        do {
            let customers = try context.fetch(customerRequest)
            print("👥 Found \(customers.count) customers in database")
        } catch {
            print("🔥 Error fetching customers: \(error)")
        }
        
        // Check employees
        let employeeRequest = NSFetchRequest<Employee>(entityName: "Employee")
        do {
            let employees = try context.fetch(employeeRequest)
            print("👷 Found \(employees.count) employees in database")
        } catch {
            print("🔥 Error fetching employees: \(error)")
        }
        
        print("🔍 === END CORE DATA DEBUG ===")
    }
    

}

struct RootView: View {
    @Environment(\.managedObjectContext) private var viewContext
    @State private var hasCompletedOnboarding = false
    
    var body: some View {
        Group {
            if hasCompletedOnboarding {
                ContentView()
            } else {
                CompanySetupView()
            }
        }
        .onAppear {
            #if DEBUG
            print("🔄 RootView appeared, checking onboarding status...")
            #endif
            checkOnboardingStatus()
        }
        .onReceive(NotificationCenter.default.publisher(for: NSNotification.Name("OnboardingCompleted"))) { _ in
            #if DEBUG
            print("🎉 Received onboarding completion notification")
            #endif
            checkOnboardingStatus()
        }
    }
    
    private func checkOnboardingStatus() {
        // Check if user has completed local onboarding
        let hasLocalData = UserDefaults.standard.bool(forKey: "hasCompletedOnboarding")
        
        // Also check if we have actual company data in Core Data
        let request: NSFetchRequest<Company> = Company.fetchRequest()
        request.fetchLimit = 1
        
        do {
            let companies = try viewContext.fetch(request)
            let hasCompanyData = !companies.isEmpty
            
            // Only consider onboarding complete if we have both the flag AND actual data
            hasCompletedOnboarding = hasLocalData && hasCompanyData
            
            print("📱 Local onboarding status: \(hasLocalData)")
            print("🏢 Company data exists: \(hasCompanyData)")
            print("✅ Final onboarding status: \(hasCompletedOnboarding)")
            
        } catch {
            print("❌ Error checking company data: \(error)")
            hasCompletedOnboarding = hasLocalData
        }
    }
}


