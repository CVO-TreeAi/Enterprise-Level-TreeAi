import SwiftUI
import CoreData

// MARK: - Redirect to New Time Tracker
struct ProjectTimeTrackingView: View {
    let project: Project
    
    var body: some View {
        TreeTimeTrackerView(project: project)
    }
}
 