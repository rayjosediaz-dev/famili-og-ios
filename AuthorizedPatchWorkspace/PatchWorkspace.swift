import SwiftUI
import UniformTypeIdentifiers

// Standalone workspace. Imported URLs are read only; no external path is retained.
private let fileLimit = 8 * 1024 * 1024
private let workspaceLimit = 48 * 1024 * 1024
private let pairLimit = 24
private let manifestLimit = 80 * 1024 * 1024

enum WorkspaceError: LocalizedError {
    case invalid(String)
    var errorDescription: String? {
        switch self { case .invalid(let message): return message }
    }
}

struct ImportedFile: Identifiable {
    let id = UUID()
    let name: String
    let data: Data
    init(url: URL) throws {
        let scoped = url.startAccessingSecurityScopedResource()
        defer { if scoped { url.stopAccessingSecurityScopedResource() } }
        let values = try url.resourceValues(forKeys: [.isRegularFileKey, .isSymbolicLinkKey, .fileSizeKey])
        guard values.isRegularFile == true, values.isSymbolicLink != true,
              let size = values.fileSize, size <= fileLimit else {
            throw WorkspaceError.invalid("Selecciona un archivo normal de hasta 8 MB.")
        }
        let bytes = try Data(contentsOf: url)
        guard bytes.count <= fileLimit else { throw WorkspaceError.invalid("El archivo supera 8 MB.") }
        name = url.lastPathComponent
        data = bytes
    }
}

struct PatchFile: Codable, Identifiable {
    var id = UUID()
    let name: String
    let original: Data
    let replacement: Data
    func bytes(active: Bool) -> Data { active ? replacement : original }
}

struct WorkspacePatch: Codable, Identifiable {
    var id = UUID()
    var name: String
    var active = false
    var files: [PatchFile]
    var byteCount: Int { files.reduce(0) { $0 + $1.original.count + $1.replacement.count } }

    func validated() throws {
        guard !name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty,
              name.count <= 100, !files.isEmpty, files.count <= pairLimit,
              byteCount <= workspaceLimit else {
            throw WorkspaceError.invalid("El parche no tiene un nombre válido o supera los límites.")
        }
        var names = Set<String>()
        var ids = Set<UUID>()
        for file in files {
            guard !file.name.isEmpty, file.name.count <= 255,
                  file.name != ".", file.name != "..",
                  !file.name.contains("/"), !file.name.contains("\\"),
                  file.name.rangeOfCharacter(from: .controlCharacters) == nil,
                  names.insert(file.name).inserted, ids.insert(file.id).inserted,
                  file.original.count <= fileLimit, file.replacement.count <= fileLimit else {
                throw WorkspaceError.invalid("Archivo inválido o nombre repetido.")
            }
        }
    }
}

@MainActor
final class WorkspaceStore: ObservableObject {
    @Published private(set) var patches: [WorkspacePatch] = []
    @Published private(set) var unavailable: String?
    private var manifest: URL?

    init() {
        do {
            let base = try FileManager.default.url(for: .applicationSupportDirectory, in: .userDomainMask, appropriateFor: nil, create: true)
            let directory = base.appendingPathComponent("AuthorizedPatchWorkspace", isDirectory: true)
            try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
            let url = directory.appendingPathComponent("workspace.json")
            manifest = url
            if FileManager.default.fileExists(atPath: url.path) {
                let size = try url.resourceValues(forKeys: [.fileSizeKey]).fileSize ?? 0
                guard size <= manifestLimit else { throw WorkspaceError.invalid("El espacio supera el límite.") }
                let saved = try JSONDecoder().decode([WorkspacePatch].self, from: Data(contentsOf: url))
                try validate(saved)
                patches = saved
            }
        } catch {
            unavailable = "No se pudo abrir el espacio de trabajo. No se sobrescribirán los datos: " + error.localizedDescription
        }
    }

    private func validate(_ list: [WorkspacePatch]) throws {
        guard list.count <= 100, Set(list.map(\.id)).count == list.count,
              list.reduce(0, { $0 + $1.byteCount }) <= workspaceLimit else {
            throw WorkspaceError.invalid("El espacio de trabajo supera 48 MB o contiene identificadores duplicados.")
        }
        try list.forEach { try $0.validated() }
    }

    private func commit(_ list: [WorkspacePatch]) throws {
        guard unavailable == nil, let manifest else {
            throw WorkspaceError.invalid("Espacio de trabajo no disponible.")
        }
        try validate(list)
        let encoded = try JSONEncoder().encode(list)
        guard encoded.count <= manifestLimit else { throw WorkspaceError.invalid("El espacio supera el límite.") }
        try encoded.write(to: manifest, options: [.atomic])
        patches = list
    }

    func add(_ patch: WorkspacePatch) throws {
        var fresh = patch
        fresh.id = UUID()
        fresh.active = false
        try commit(patches + [fresh])
    }

    func setActive(_ id: UUID, _ active: Bool) throws {
        var list = patches
        guard let index = list.firstIndex(where: { $0.id == id }) else { return }
        list[index].active = active
        try commit(list)
    }

    func remove(_ id: UUID) throws { try commit(patches.filter { $0.id != id }) }
}

struct ExportDocument: FileDocument {
    static var readableContentTypes: [UTType] { [.data, .json] }
    var bytes: Data
    init(bytes: Data) { self.bytes = bytes }
    init(configuration: ReadConfiguration) throws {
        guard let bytes = configuration.file.regularFileContents else {
            throw WorkspaceError.invalid("Documento no válido.")
        }
        self.bytes = bytes
    }
    func fileWrapper(configuration: WriteConfiguration) throws -> FileWrapper {
        FileWrapper(regularFileWithContents: bytes)
    }
}

struct PatchWorkspaceView: View {
    @StateObject private var store = WorkspaceStore()
    @State private var name = ""
    @State private var originals: [ImportedFile] = []
    @State private var replacements: [ImportedFile] = []
    @State private var creating = false
    @State private var importer = false
    @State private var mode: ImportMode = .originals
    @State private var exporter = false
    @State private var exportDocument: ExportDocument?
    @State private var exportName = "archivo"
    @State private var exportType: UTType = .data
    @State private var failure: String?
    @State private var pendingDelete: UUID?
    @State private var showDelete = false

    enum ImportMode { case originals, replacements, patch }

    var body: some View {
        NavigationStack {
            List {
                Section {
                    if let unavailable = store.unavailable {
                        Text(unavailable).foregroundColor(.red)
                    } else {
                        Button { creating.toggle() } label: {
                            Label(creating ? "Cerrar formulario" : "Nuevo parche", systemImage: "plus.circle.fill")
                        }
                        Button { open(.patch) } label: {
                            Label("Importar parche", systemImage: "square.and.arrow.down")
                        }
                    }
                } footer: {
                    Text("Solo copias importadas en este espacio de trabajo. No se modifican archivos de otras apps.")
                }

                if creating && store.unavailable == nil {
                    Section("Crear parche") {
                        TextField("Nombre del parche", text: $name)
                        Button { open(.originals) } label: {
                            Label("Originales (\(originals.count))", systemImage: "doc")
                        }
                        ForEach(originals) { file in Text(file.name).font(.caption) }
                        Button { open(.replacements) } label: {
                            Label("Reemplazos (\(replacements.count))", systemImage: "doc.badge.plus")
                        }
                        ForEach(replacements) { file in Text(file.name).font(.caption) }
                        Text("Para varios archivos, selecciona los originales y los reemplazos con los mismos nombres.").font(.caption).foregroundColor(.secondary)
                        Button("Guardar parche", action: makePatch)
                            .disabled(name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || originals.isEmpty || replacements.isEmpty)
                    }
                }

                ForEach(store.patches) { patch in
                    Section {
                        Toggle(isOn: Binding(get: { store.patches.first(where: { $0.id == patch.id })?.active ?? false },
                                             set: { active in perform { try store.setActive(patch.id, active) } })) {
                            Label(patch.active ? "Activado" : "Desactivado", systemImage: patch.active ? "checkmark.shield.fill" : "shield")
                        }
                        .tint(.green)
                        Text(patch.active ? "Versión nueva seleccionada" : "Versión original restaurada")
                            .font(.caption).foregroundColor(.secondary)
                        ForEach(patch.files) { file in
                            Button {
                                prepareExport(file.bytes(active: patch.active), name: file.name, type: .data)
                            } label: {
                                HStack {
                                    Image(systemName: "doc")
                                    Text(file.name).lineLimit(2)
                                    Spacer()
                                    Image(systemName: "square.and.arrow.up")
                                }
                            }
                        }
                        Button {
                            perform {
                                prepareExport(try JSONEncoder().encode(patch), name: "parche.json", type: .json)
                            }
                        } label: {
                            Label("Exportar parche", systemImage: "square.and.arrow.up")
                        }
                        Button(role: .destructive) { pendingDelete = patch.id; showDelete = true } label: {
                            Label("Eliminar parche", systemImage: "trash")
                        }
                    } header: {
                        Text(patch.name)
                    }
                }
            }
            .navigationTitle("Parches")
            .fileImporter(isPresented: $importer, allowedContentTypes: mode == .patch ? [.json] : [.data], allowsMultipleSelection: mode != .patch) { result in
                perform {
                    let urls = try result.get()
                    guard !urls.isEmpty else { return }
                    if mode == .patch {
                        guard let url = urls.first else { return }
                        let scoped = url.startAccessingSecurityScopedResource()
                        defer { if scoped { url.stopAccessingSecurityScopedResource() } }
                        let values = try url.resourceValues(forKeys: [.isRegularFileKey, .isSymbolicLinkKey, .fileSizeKey])
                        guard values.isRegularFile == true, values.isSymbolicLink != true,
                              let size = values.fileSize, size <= manifestLimit else {
                            throw WorkspaceError.invalid("El paquete no es válido o es demasiado grande.")
                        }
                        let data = try Data(contentsOf: url)
                        guard data.count <= manifestLimit else { throw WorkspaceError.invalid("El paquete supera el límite.") }
                        try store.add(JSONDecoder().decode(WorkspacePatch.self, from: data))
                    } else {
                        guard urls.count <= pairLimit else { throw WorkspaceError.invalid("Selecciona hasta 24 archivos.") }
                        let files = try urls.map { try ImportedFile(url: $0) }
                        guard files.reduce(0, { $0 + $1.data.count }) <= workspaceLimit else {
                            throw WorkspaceError.invalid("La selección supera 48 MB.")
                        }
                        if mode == .originals { originals = files } else { replacements = files }
                    }
                }
            }
            .fileExporter(isPresented: $exporter, document: exportDocument, contentType: exportType, defaultFilename: exportName) { result in
                if case .failure(let error) = result { failure = error.localizedDescription }
                exportDocument = nil
            }
            .alert("No se pudo completar", isPresented: Binding(get: { failure != nil }, set: { if !$0 { failure = nil } })) {
                Button("Aceptar", role: .cancel) { failure = nil }
            } message: { Text(failure ?? "") }
            .confirmationDialog("¿Eliminar las copias de este parche?", isPresented: $showDelete, titleVisibility: .visible) {
                Button("Eliminar", role: .destructive) {
                    if let id = pendingDelete { perform { try store.remove(id) } }
                    pendingDelete = nil
                }
                Button("Cancelar", role: .cancel) { pendingDelete = nil }
            }
        }
    }

    private func open(_ newMode: ImportMode) {
        mode = newMode
        importer = true
    }

    private func perform(_ action: () throws -> Void) {
        do { try action() } catch { failure = error.localizedDescription }
    }

    private func makePatch() {
        perform {
            guard originals.count == replacements.count, !originals.isEmpty else {
                throw WorkspaceError.invalid("Selecciona la misma cantidad de originales y reemplazos.")
            }
            var files: [PatchFile] = []
            if originals.count == 1 {
                files = [PatchFile(name: originals[0].name, original: originals[0].data, replacement: replacements[0].data)]
            } else {
                for original in originals {
                    let matches = replacements.filter { $0.name == original.name }
                    guard matches.count == 1, let replacement = matches.first else {
                        throw WorkspaceError.invalid("Cada original debe tener un reemplazo con el mismo nombre.")
                    }
                    files.append(PatchFile(name: original.name, original: original.data, replacement: replacement.data))
                }
            }
            try store.add(WorkspacePatch(name: name.trimmingCharacters(in: .whitespacesAndNewlines), files: files))
            name = ""
            originals = []
            replacements = []
            creating = false
        }
    }

    private func prepareExport(_ bytes: Data, name: String, type: UTType) {
        exportDocument = ExportDocument(bytes: bytes)
        exportName = name
        exportType = type
        exporter = true
    }
}

@main
struct AuthorizedPatchApp: App {
    var body: some Scene {
        WindowGroup { PatchWorkspaceView().preferredColorScheme(.dark) }
    }
}
