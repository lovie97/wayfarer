import SwiftUI
import UniformTypeIdentifiers

struct RouteDocumentPicker: UIViewControllerRepresentable {
    let onResult: (Result<URL, Error>) -> Void
    func makeCoordinator() -> Coordinator { Coordinator(onResult) }
    func makeUIViewController(context: Context) -> UIDocumentPickerViewController {
        let picker = UIDocumentPickerViewController(forOpeningContentTypes: [UTType(filenameExtension: "gpx") ?? .xml, .xml], asCopy: true)
        picker.allowsMultipleSelection = false; picker.delegate = context.coordinator
        return picker
    }
    func updateUIViewController(_ uiViewController: UIDocumentPickerViewController, context: Context) {}
    final class Coordinator: NSObject, UIDocumentPickerDelegate {
        let completion: (Result<URL, Error>) -> Void
        init(_ completion: @escaping (Result<URL, Error>) -> Void) { self.completion = completion }
        func documentPicker(_ controller: UIDocumentPickerViewController, didPickDocumentsAt urls: [URL]) {
            guard let url = urls.first else { return }; completion(.success(url))
        }
    }
}
struct RouteExportFile: Identifiable { let id = UUID(); let url: URL }
struct RouteFileExporter: UIViewControllerRepresentable {
    let url: URL
    func makeUIViewController(context: Context) -> UIDocumentPickerViewController { UIDocumentPickerViewController(forExporting: [url], asCopy: true) }
    func updateUIViewController(_ controller: UIDocumentPickerViewController, context: Context) {}
}

struct JoystickCard: View {
    @Environment(AppModel.self) private var appModel
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    let controller: JoystickController
    let onStop: () -> Void
    let onClose: () -> Void
    @State private var confirmsStop = false
    var body: some View {
        VStack(spacing: 12) {
            let titleLayout = dynamicTypeSize.isAccessibilitySize ? AnyLayout(VStackLayout(alignment: .leading, spacing: 8)) : AnyLayout(HStackLayout())
            titleLayout {
                Label("Joystick", systemImage: "gamecontroller.fill").font(.headline)
                if !dynamicTypeSize.isAccessibilitySize { Spacer() }
                Text(appModel.routeUnits.speedString(controller.liveSpeed)).font(.subheadline.monospacedDigit())
                Button(action: onClose) { Image(systemName: "xmark.circle.fill").frame(width: 44, height: 44) }.accessibilityLabel("Hold position and close joystick")
            }
            if controller.isStarting { HStack { ProgressView(); Text("Starting location…") } }
            else {
                HStack(spacing: 20) {
                    ZStack {
                        Circle().fill(.teal.opacity(0.12)).frame(width: 132, height: 132)
                        Image(systemName: "arrow.up.and.down.and.arrow.left.and.right").font(.system(size: 70, weight: .ultraLight)).foregroundStyle(.teal.opacity(0.4))
                        Circle().fill(.teal.gradient).frame(width: 48, height: 48).offset(x: controller.inputX * 42, y: controller.inputY * 42)
                    }
                    .contentShape(Circle())
                    .gesture(DragGesture(minimumDistance: 0).onChanged { value in
                        let x = (value.location.x - 66) / 42, y = (value.location.y - 66) / 42
                        let scale = max(1, hypot(x, y)); controller.inputX = x / scale; controller.inputY = y / scale
                    }.onEnded { _ in controller.inputX = 0; controller.inputY = 0 })
                    .accessibilityLabel("Movement joystick")
                    .accessibilityHint("Use the direction buttons to move one step.")
                    VStack(spacing: 6) {
                        directionButton("North", symbol: "arrow.up", x: 0, y: -1)
                        HStack { directionButton("West", symbol: "arrow.left", x: -1, y: 0); directionButton("East", symbol: "arrow.right", x: 1, y: 0) }
                        directionButton("South", symbol: "arrow.down", x: 0, y: 1)
                    }
                    Spacer(minLength: 0)
                }.frame(maxWidth: .infinity)
                let speedLayout = dynamicTypeSize.isAccessibilitySize ? AnyLayout(VStackLayout(alignment: .leading, spacing: 8)) : AnyLayout(HStackLayout())
                speedLayout { Text("Maximum speed"); Slider(value: Binding(get: { controller.maximumSpeed }, set: { controller.maximumSpeed = $0 }), in: 0.5...30) }
                Text(appModel.routeUnits.speedString(controller.maximumSpeed)).font(.caption).foregroundStyle(.secondary)
            }
            Button("Stop & Restore", role: .destructive) { confirmsStop = true }.buttonStyle(.bordered)
        }
        .padding(16).background(.regularMaterial, in: RoundedRectangle(cornerRadius: 24))
        .confirmationDialog("Stop and restore your real location?", isPresented: $confirmsStop, titleVisibility: .visible) {
            Button("Stop & Restore", role: .destructive, action: onStop)
        }
    }
    private func directionButton(_ name: String, symbol: String, x: Double, y: Double) -> some View {
        Button {
            controller.inputX = x; controller.inputY = y
            Task { @MainActor in
                try? await Task.sleep(for: .milliseconds(400)); controller.inputX = 0; controller.inputY = 0
            }
        } label: { Image(systemName: symbol).font(.system(size: 20, weight: .semibold)).frame(width: 44, height: 44) }
        .buttonStyle(.bordered).accessibilityLabel(L10n.t("Move \(name)"))
    }
}
