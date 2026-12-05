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
    @AppStorage("joystickOnLeft") private var onLeft = true
    @State private var showsOptions = false
    let controller: JoystickController
    let onClose: () -> Void
    var body: some View {
        HStack(alignment: .bottom) {
            if !onLeft { Spacer(minLength: 0) }
            VStack(spacing: 8) {
                HStack(spacing: 4) {
                    Button { showsOptions = true; resetInput() } label: { Image(systemName: "slider.horizontal.3").frame(width: 44, height: 44) }.accessibilityLabel("Joystick options")
                    Button(action: onClose) { Image(systemName: "xmark").frame(width: 44, height: 44) }.accessibilityLabel("Hold position and close joystick")
                }.wayfarerPanel(radius: 16)
                ZStack {
                    Circle().fill(.regularMaterial).overlay { Circle().strokeBorder(WayfarerStyle.accent.opacity(0.3), lineWidth: 1) }
                    Image(systemName: "arrow.up.and.down.and.arrow.left.and.right").font(.system(size: 66, weight: .ultraLight)).foregroundStyle(WayfarerStyle.accent.opacity(0.4))
                    Circle().fill(WayfarerStyle.accent.gradient).frame(width: 44, height: 44).offset(x: controller.inputX * 40, y: controller.inputY * 40)
                    if controller.isStarting { ProgressView() }
                }
                .frame(width: 132, height: 132).contentShape(Circle())
                .gesture(DragGesture(minimumDistance: 0).onChanged { value in
                    guard !controller.isStarting, !showsOptions else { return }
                    let x = (value.location.x - 66) / 40, y = (value.location.y - 66) / 40
                    let scale = max(1, hypot(x, y)); controller.inputX = x / scale; controller.inputY = y / scale
                }.onEnded { _ in resetInput() })
                .accessibilityLabel("Movement joystick")
                .accessibilityHint("Use Joystick options for direction buttons and speed.")
                .accessibilityAction(named: Text("Move North")) { step(x: 0, y: -1) }
                .accessibilityAction(named: Text("Move South")) { step(x: 0, y: 1) }
                .accessibilityAction(named: Text("Move West")) { step(x: -1, y: 0) }
                .accessibilityAction(named: Text("Move East")) { step(x: 1, y: 0) }
                Text(appModel.routeUnits.speedString(controller.liveSpeed)).font(.caption.monospacedDigit())
                    .padding(.horizontal, 10).padding(.vertical, 4).wayfarerPanel(radius: 10)
            }
            if onLeft { Spacer(minLength: 0) }
        }
        .onDisappear { resetInput() }
        .sheet(isPresented: $showsOptions) {
            NavigationStack {
                Form {
                    Picker("Movement mode", selection: Binding(get: { controller.mode }, set: { controller.mode = $0 })) {
                        ForEach(MovementMode.allCases) { Text(LocalizedStringKey($0.title)).tag($0) }
                    }
                    VStack(alignment: .leading) {
                        LabeledContent("Maximum speed", value: appModel.routeUnits.speedString(controller.maximumSpeed))
                        Slider(value: Binding(get: { controller.maximumSpeed }, set: { controller.maximumSpeed = $0 }), in: controller.mode.speedRange).accessibilityLabel("Maximum speed")
                    }
                    Toggle("Joystick on left", isOn: $onLeft)
                    Section("Move one step") {
                        HStack {
                            direction("North", symbol: "arrow.up", x: 0, y: -1)
                            direction("South", symbol: "arrow.down", x: 0, y: 1)
                            direction("West", symbol: "arrow.left", x: -1, y: 0)
                            direction("East", symbol: "arrow.right", x: 1, y: 0)
                        }
                    }
                }
                .localizedNavigationTitle("Joystick options")
                .toolbar { ToolbarItem(placement: .confirmationAction) { Button("Done") { resetInput(); showsOptions = false } } }
            }.presentationDetents([.medium, .large]).liveAppLanguage()
        }
    }
    private func resetInput() { controller.inputX = 0; controller.inputY = 0 }
    private func step(x: Double, y: Double) {
        guard !controller.isStarting else { return }
        controller.inputX = x; controller.inputY = y
        Task { @MainActor in try? await Task.sleep(for: .milliseconds(400)); resetInput() }
    }
    private func direction(_ name: String, symbol: String, x: Double, y: Double) -> some View {
        Button { step(x: x, y: y) } label: { Image(systemName: symbol).frame(minWidth: 44, minHeight: 44) }
            .buttonStyle(.bordered).accessibilityLabel(L10n.t("Move \(name)"))
    }
}
