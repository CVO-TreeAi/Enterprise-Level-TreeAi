import SwiftUI

struct LogWeightView: View {
    @StateObject private var calculator = LogWeightCalculator()
    @State private var selectedSpecies: TreeSpecies = .oak
    @State private var diameter: String = ""
    @State private var length: String = ""
    @State private var useMetric: Bool = false
    @State private var showSafetyInfo: Bool = false
    
    var body: some View {
        ScrollView {
            VStack(spacing: 20) {
                // Header
                headerView
                
                // Input Section
                inputSection
                
                // Results Section
                if calculator.calculatedWeight > 0 {
                    resultsSection
                }
                
                // Safety Section
                safetySection
                
                Spacer()
            }
            .padding()
        }
        .navigationTitle("LogWeight")
        .navigationBarTitleDisplayMode(.large)
        .toolbar {
            ToolbarItem(placement: .navigationBarTrailing) {
                Button(useMetric ? "Metric" : "Imperial") {
                    useMetric.toggle()
                }
                .foregroundColor(.blue)
            }
        }
    }
    
    private var headerView: some View {
        VStack(spacing: 8) {
            Image(systemName: "tree")
                .font(.system(size: 40))
                .foregroundColor(.green)
            
            Text("Log Weight Calculator")
                .font(.title2)
                .compatibleFontWeight(.semibold)
            
            Text("Brought to you by TreeAI")
                .font(.caption)
                .foregroundColor(.secondary)
        }
        .padding()
        .background(Color.green.opacity(0.1))
        .cornerRadius(12)
    }
    
    private var inputSection: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("Log Specifications")
                .font(.headline)
                .compatibleFontWeight(.semibold)
            
            // Species Picker
            VStack(alignment: .leading, spacing: 8) {
                Text("Tree Species")
                    .font(.subheadline)
                    .compatibleFontWeight(.medium)
                
                Picker("Species", selection: $selectedSpecies) {
                    ForEach(TreeSpecies.allCases, id: \.self) { species in
                        Text(species.displayName).tag(species)
                    }
                }
                .pickerStyle(MenuPickerStyle())
                .padding(12)
                .background(Color(.systemGray6))
                .cornerRadius(8)
            }
            
            // Diameter Input
            VStack(alignment: .leading, spacing: 8) {
                Text("Diameter (\(useMetric ? "cm" : "inches"))")
                    .font(.subheadline)
                    .compatibleFontWeight(.medium)
                
                TextField("Enter diameter", text: $diameter)
                    .keyboardType(.decimalPad)
                    .padding(12)
                    .background(Color(.systemGray6))
                    .cornerRadius(8)
            }
            
            // Length Input
            VStack(alignment: .leading, spacing: 8) {
                Text("Length (\(useMetric ? "meters" : "feet"))")
                    .font(.subheadline)
                    .compatibleFontWeight(.medium)
                
                TextField("Enter length", text: $length)
                    .keyboardType(.decimalPad)
                    .padding(12)
                    .background(Color(.systemGray6))
                    .cornerRadius(8)
            }
            
            // Calculate Button
            Button(action: calculateWeight) {
                Text("Calculate Weight")
                    .font(.headline)
                    .foregroundColor(.white)
                    .frame(maxWidth: .infinity)
                    .padding()
                    .background(Color.green)
                    .cornerRadius(12)
            }
            .disabled(diameter.isEmpty || length.isEmpty)
        }
        .padding()
        .background(Color(.systemBackground))
        .cornerRadius(12)
        .shadow(radius: 2)
    }
    
    private var resultsSection: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("Results")
                .font(.headline)
                .compatibleFontWeight(.semibold)
            
            VStack(spacing: 12) {
                resultRow(title: "Species", value: selectedSpecies.displayName)
                resultRow(title: "Diameter", value: "\(diameter) \(useMetric ? "cm" : "in")")
                resultRow(title: "Length", value: "\(length) \(useMetric ? "m" : "ft")")
                
                Divider()
                
                HStack {
                    Text("Estimated Weight:")
                        .font(.headline)
                        .compatibleFontWeight(.semibold)
                    
                    Spacer()
                    
                    Text(String(format: "%.1f %@", calculator.calculatedWeight, useMetric ? "kg" : "lbs"))
                        .font(.title2)
                        .compatibleFontWeight(.bold)
                        .foregroundColor(.green)
                }
                
                Text("Density: \(String(format: "%.1f", useMetric ? selectedSpecies.density : selectedSpecies.density * 0.062428)) \(useMetric ? "kg/m³" : "lbs/ft³")")
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
        }
        .padding()
        .background(Color(.systemBackground))
        .cornerRadius(12)
        .shadow(radius: 2)
    }
    
    private var safetySection: some View {
        VStack(alignment: .leading, spacing: 16) {
            Button(action: { showSafetyInfo.toggle() }) {
                HStack {
                    Image(systemName: "exclamationmark.triangle")
                        .foregroundColor(.orange)
                    
                    Text("Safety Information")
                        .font(.headline)
                        .compatibleFontWeight(.semibold)
                    
                    Spacer()
                    
                    Image(systemName: showSafetyInfo ? "chevron.up" : "chevron.down")
                        .foregroundColor(.secondary)
                }
            }
            .foregroundColor(.primary)
            
            if showSafetyInfo {
                VStack(alignment: .leading, spacing: 12) {
                    safetyItem(icon: "exclamationmark.circle", text: "Always add 20-30% safety margin to calculated weight")
                    safetyItem(icon: "eye", text: "Inspect logs for defects that may affect density")
                    safetyItem(icon: "drop", text: "Consider moisture content - green wood is heavier")
                    safetyItem(icon: "wind", text: "Check weather conditions before lifting operations")
                    
                    if let safetyNote = selectedSpecies.safetyNote {
                        Text(safetyNote)
                            .font(.caption)
                            .foregroundColor(.orange)
                            .padding(.top, 8)
                    }
                }
            }
        }
        .padding()
        .background(Color(.systemBackground))
        .cornerRadius(12)
        .shadow(radius: 2)
    }
    
    private func resultRow(title: String, value: String) -> some View {
        HStack {
            Text(title)
                .font(.subheadline)
                .foregroundColor(.secondary)
            
            Spacer()
            
            Text(value)
                .font(.subheadline)
                .compatibleFontWeight(.medium)
        }
    }
    
    private func safetyItem(icon: String, text: String) -> some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: icon)
                .foregroundColor(.orange)
                .frame(width: 20)
            
            Text(text)
                .font(.caption)
                .foregroundColor(.secondary)
        }
    }
    
    private func calculateWeight() {
        guard let diameterValue = Double(diameter),
              let lengthValue = Double(length) else {
            return
        }
        
        calculator.calculateWeight(
            species: selectedSpecies,
            diameter: diameterValue,
            length: lengthValue,
            useMetric: useMetric
        )
    }
}

#Preview {
    LogWeightView()
} 