import SwiftUI

struct HealthMonitorView: View {
    @EnvironmentObject var flockVM: FlockViewModel
    @State private var selectedFlockId: UUID? = nil

    var selectedFlock: Flock? {
        guard let id = selectedFlockId else { return flockVM.flocks.first }
        return flockVM.flocks.first { $0.id == id }
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 20) {
                // Farm-wide health
                FarmHealthOverview()
                    .padding(.horizontal)

                // Flock selector
                if flockVM.flocks.count > 1 {
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 10) {
                            ForEach(flockVM.flocks) { flock in
                                Button {
                                    withAnimation { selectedFlockId = flock.id }
                                } label: {
                                    HStack(spacing: 6) {
                                        Text(flock.type.icon)
                                        Text(flock.name)
                                            .font(FarmFont.caption())
                                    }
                                    .padding(.horizontal, 14)
                                    .padding(.vertical, 8)
                                    .background(selectedFlockId == flock.id || (selectedFlockId == nil && flock.id == flockVM.flocks.first?.id) ? Color.farmGreen : Color.secondary.opacity(0.1))
                                    .foregroundColor(selectedFlockId == flock.id || (selectedFlockId == nil && flock.id == flockVM.flocks.first?.id) ? .white : .primary)
                                    .cornerRadius(20)
                                }
                            }
                        }
                        .padding(.horizontal)
                    }
                }

                // Flock health detail
                if let flock = selectedFlock {
                    FlockHealthDetail(flock: flock)
                        .padding(.horizontal)
                }

                // Health checks history
                FarmSectionHeader(title: "Recent Health Checks")
                let checks = flockVM.healthChecks.sorted { $0.date > $1.date }.prefix(10)
                if checks.isEmpty {
                    FarmEmptyState(icon: "heart.fill", title: "No Health Checks", message: "Log health checks from the Flock Details screen.")
                } else {
                    LazyVStack(spacing: 8) {
                        ForEach(checks) { check in
                            HealthCheckRow(check: check)
                        }
                    }
                    .padding(.horizontal)
                }

                // Photo diagnosis info card
                PhotoDiagnosisCard()
                    .padding(.horizontal)

                Spacer(minLength: 20)
            }
            .padding(.top, 8)
        }
        .navigationTitle("Health Monitor")
        .navigationBarTitleDisplayMode(.large)
    }
}

struct FarmHealthOverview: View {
    @EnvironmentObject var flockVM: FlockViewModel

    var overallScore: Int {
        guard !flockVM.flocks.isEmpty else { return 0 }
        let scores = flockVM.flocks.map { flockVM.healthScore(for: $0) }
        return scores.reduce(0, +) / scores.count
    }

    var body: some View {
        HStack(spacing: 16) {
            ZStack {
                Circle()
                    .stroke(Color.secondary.opacity(0.15), lineWidth: 12)
                    .frame(width: 90, height: 90)
                Circle()
                    .trim(from: 0, to: CGFloat(overallScore) / 100)
                    .stroke(flockVM.overallFarmHealth().color, style: StrokeStyle(lineWidth: 12, lineCap: .round))
                    .rotationEffect(.degrees(-90))
                    .frame(width: 90, height: 90)
                VStack(spacing: 1) {
                    Text("\(overallScore)")
                        .font(FarmFont.number(22))
                    Text("Farm")
                        .font(FarmFont.caption(10))
                        .foregroundColor(.secondary)
                }
            }

            VStack(alignment: .leading, spacing: 8) {
                Text("Farm Health Score")
                    .font(FarmFont.headline())
                HealthBadge(status: flockVM.overallFarmHealth())
                HStack(spacing: 12) {
                    let healthy = flockVM.flocks.filter { flockVM.healthStatus(for: $0) == .healthy }.count
                    let warning = flockVM.flocks.filter { flockVM.healthStatus(for: $0) == .warning }.count
                    let risk = flockVM.flocks.filter { flockVM.healthStatus(for: $0) == .risk }.count
                    StatusPill(count: healthy, status: .healthy)
                    StatusPill(count: warning, status: .warning)
                    StatusPill(count: risk, status: .risk)
                }
            }
            Spacer()
        }
        .padding(16)
        .farmCard()
    }
}

struct StatusPill: View {
    let count: Int
    let status: HealthStatus

    var body: some View {
        HStack(spacing: 4) {
            Circle().fill(status.color).frame(width: 8, height: 8)
            Text("\(count)")
                .font(FarmFont.caption(12))
                .foregroundColor(.primary)
        }
    }
}

struct FlockHealthDetail: View {
    let flock: Flock
    @EnvironmentObject var flockVM: FlockViewModel
    @State private var showAddCheck = false

    var score: Int { flockVM.healthScore(for: flock) }
    var status: HealthStatus { flockVM.healthStatus(for: flock) }

    var body: some View {
        VStack(spacing: 12) {
            HStack {
                VStack(alignment: .leading) {
                    Text(flock.name)
                        .font(FarmFont.headline())
                    Text("\(flock.count) \(flock.type.rawValue) • \(flock.ageInWeeks)w old")
                        .font(FarmFont.caption())
                        .foregroundColor(.secondary)
                }
                Spacer()
                HealthBadge(status: status)
            }

            // Score bar
            VStack(alignment: .leading, spacing: 6) {
                HStack {
                    Text("Health Score")
                        .font(FarmFont.caption())
                        .foregroundColor(.secondary)
                    Spacer()
                    Text("\(score)/100")
                        .font(FarmFont.headline())
                        .foregroundColor(status.color)
                }
                GeometryReader { geo in
                    ZStack(alignment: .leading) {
                        RoundedRectangle(cornerRadius: 6).fill(Color.secondary.opacity(0.15)).frame(height: 10)
                        RoundedRectangle(cornerRadius: 6).fill(status.color)
                            .frame(width: geo.size.width * CGFloat(score) / 100, height: 10)
                    }
                }
                .frame(height: 10)
            }

            if flock.type == .layers {
                HStack {
                    HealthMetric(label: "Laying Rate", value: String(format: "%.0f%%", flock.expectedLayingRate * 100), color: .farmYellow)
                    HealthMetric(label: "Predicted/day", value: "\(flock.predictedEggsPerDay) eggs", color: .farmGreen)
                }
            }

            Button { showAddCheck = true } label: {
                Label("Log Health Check", systemImage: "plus.circle")
                    .font(FarmFont.body(14))
            }
            .buttonStyle(FarmSecondaryButton(color: .farmGreen))
        }
        .padding(16)
        .farmCard()
        .sheet(isPresented: $showAddCheck) {
            AddHealthCheckView(flockId: flock.id)
        }
    }
}

struct HealthMetric: View {
    let label: String
    let value: String
    let color: Color

    var body: some View {
        VStack(spacing: 4) {
            Text(value).font(FarmFont.headline()).foregroundColor(color)
            Text(label).font(FarmFont.caption(11)).foregroundColor(.secondary)
        }
        .frame(maxWidth: .infinity)
        .padding(10)
        .background(color.opacity(0.08))
        .cornerRadius(10)
    }
}

struct HealthCheckRow: View {
    let check: HealthCheck
    @EnvironmentObject var flockVM: FlockViewModel

    var flockName: String {
        flockVM.flocks.first { $0.id == check.flockId }?.name ?? "Unknown"
    }

    var body: some View {
        HStack(spacing: 12) {
            ZStack {
                Circle()
                    .fill(check.status.color.opacity(0.15))
                    .frame(width: 44, height: 44)
                Image(systemName: check.status.icon)
                    .foregroundColor(check.status.color)
                    .font(.system(size: 18))
            }
            VStack(alignment: .leading, spacing: 3) {
                Text(flockName)
                    .font(FarmFont.body(14))
                    .foregroundColor(.primary)
                HStack(spacing: 8) {
                    Text(check.date, style: .date)
                    if check.mortalityRate > 0 {
                        Text("Mortality: \(String(format: "%.1f%%", check.mortalityRate))")
                            .foregroundColor(.farmRed)
                    }
                }
                .font(FarmFont.caption(11))
                .foregroundColor(.secondary)
            }
            Spacer()
            Text("\(check.score)")
                .font(FarmFont.number(22))
                .foregroundColor(check.status.color)
        }
        .padding(12)
        .farmCard()
    }
}

struct PhotoDiagnosisCard: View {
    @State private var showImagePicker = false
    @State private var diagnosisResult = ""
    @State private var isAnalyzing = false
    @State private var selectedImage: UIImage? = nil

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Image(systemName: "camera.viewfinder")
                    .foregroundColor(.farmGreen)
                    .font(.system(size: 20))
                Text("Photo Diagnosis")
                    .font(FarmFont.headline())
                Spacer()
                Text("AI Powered")
                    .font(FarmFont.caption(10))
                    .foregroundColor(.white)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 3)
                    .background(Color.farmBlue)
                    .cornerRadius(6)
            }

            Text("Take a photo of a bird to check for visible health issues.")
                .font(FarmFont.body(13))
                .foregroundColor(.secondary)

            if let img = selectedImage {
                Image(uiImage: img)
                    .resizable()
                    .scaledToFill()
                    .frame(height: 150)
                    .clipped()
                    .cornerRadius(10)
            }

            if isAnalyzing {
                HStack {
                    ProgressView()
                    Text("Analyzing photo...")
                        .font(FarmFont.caption())
                        .foregroundColor(.secondary)
                }
            }

            if !diagnosisResult.isEmpty {
                Text(diagnosisResult)
                    .font(FarmFont.body(13))
                    .padding(12)
                    .background(Color.farmGreen.opacity(0.08))
                    .cornerRadius(10)
                    .transition(.opacity.combined(with: .move(edge: .bottom)))
            }

            Button {
                showImagePicker = true
            } label: {
                Label("Take / Choose Photo", systemImage: "camera.fill")
            }
            .buttonStyle(FarmPrimaryButton(color: .farmGreen))
        }
        .padding(16)
        .farmCard()
        .sheet(isPresented: $showImagePicker) {
            ImagePickerView(image: $selectedImage, onImageSelected: analyzeImage)
        }
        .animation(.spring(response: 0.4, dampingFraction: 0.8), value: diagnosisResult)
    }

    private func analyzeImage(_ image: UIImage) {
        isAnalyzing = true
        diagnosisResult = ""
        // Simulated AI analysis after 2 seconds
        DispatchQueue.main.asyncAfter(deadline: .now() + 2.0) {
            isAnalyzing = false
            let results = [
                "✅ Bird appears healthy. Feathers look good, posture is normal.",
                "⚠️ Possible feather pecking detected. Check flock density and stress levels.",
                "⚠️ Bird appears lethargic. Consider isolating and consulting a vet.",
                "✅ No visible signs of disease. Feather condition: Good.",
                "⚠️ Possible respiratory issue. Monitor for labored breathing. Vet consultation advised."
            ]
            withAnimation { diagnosisResult = results.randomElement() ?? "" }
        }
    }
}

// Simple image picker wrapper
struct ImagePickerView: UIViewControllerRepresentable {
    @Binding var image: UIImage?
    let onImageSelected: (UIImage) -> Void
    @Environment(\.presentationMode) var presentationMode

    func makeUIViewController(context: Context) -> UIImagePickerController {
        let picker = UIImagePickerController()
        picker.delegate = context.coordinator
        picker.sourceType = UIImagePickerController.isSourceTypeAvailable(.camera) ? .camera : .photoLibrary
        return picker
    }

    func updateUIViewController(_ uiViewController: UIImagePickerController, context: Context) {}

    func makeCoordinator() -> Coordinator { Coordinator(self) }

    class Coordinator: NSObject, UIImagePickerControllerDelegate, UINavigationControllerDelegate {
        let parent: ImagePickerView
        init(_ parent: ImagePickerView) { self.parent = parent }

        func imagePickerController(_ picker: UIImagePickerController, didFinishPickingMediaWithInfo info: [UIImagePickerController.InfoKey : Any]) {
            if let img = info[.originalImage] as? UIImage {
                parent.image = img
                parent.onImageSelected(img)
            }
            parent.presentationMode.wrappedValue.dismiss()
        }

        func imagePickerControllerDidCancel(_ picker: UIImagePickerController) {
            parent.presentationMode.wrappedValue.dismiss()
        }
    }
}
