import SwiftUI
import UniformTypeIdentifiers

struct Editor: View {
    @State var item: Item
    let store: Inventory
    let saved: (Item) -> Void
    @State private var jpeg: Data?
    @State private var error = ""
    @FocusState private var focus: Bool
    @Environment(\.dismiss) private var dismiss

    func choose() {
        let panel = NSOpenPanel()
        panel.allowedContentTypes = [.image]
        guard panel.runModal() == .OK, let url = panel.url else { return }
        guard let source = CGImageSourceCreateWithURL(url as CFURL, nil),
              let image = Inventory.scaled(source, size: 2000),
              let data = NSBitmapImageRep(cgImage: image).representation(using: .jpeg, properties: [.compressionFactor: 0.9]) else {
            error = "Can't read this image. Try another photo."
            return
        }
        jpeg = data
        item.photo = UUID()
        error = ""
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 18) {
            Text(store.library.items.contains(where: { $0.id == item.id }) ? "Edit item" : "Add item").font(.largeTitle.bold())
            HStack(spacing: 20) {
                Button(action: choose) {
                    Photo(image: jpeg.flatMap { NSImage(data: $0) } ?? store.image(item.photo))
                        .frame(width: 95, height: 95)
                }.buttonStyle(.plain)
                VStack(alignment: .leading) {
                    Button(item.photo == nil ? "Choose photo…" : "Change photo…", action: choose)
                    if item.photo != nil {
                        Button("Remove photo") { jpeg = nil; item.photo = nil }
                    }
                }
            }
            TextField("Item name", text: $item.name).focused($focus).font(.title2)
            HStack {
                Image(systemName: "folder")
                TextField("Location, e.g. Desk / Top drawer", text: $item.location)
                if !store.library.folders.isEmpty {
                    Menu("Choose") {
                        ForEach(store.library.folders, id: \.self) { path in
                            Button(path) { item.location = path }
                        }
                    }.fixedSize()
                }
            }
            TextField("Notes", text: $item.notes, axis: .vertical).lineLimit(2...5)
            Stepper("Quantity   \(item.quantity)", value: $item.quantity, in: 1...99999)
            if !error.isEmpty { Text(error).foregroundStyle(.red) }
            HStack {
                Spacer()
                Button("Cancel") { dismiss() }.keyboardShortcut(.cancelAction)
                Button("Save") {
                    item.name = item.name.trimmed
                    item.location = item.location.pathParts.joined(separator: " / ")
                    do {
                        try store.save(item, jpeg: jpeg)
                        saved(item)
                    } catch { self.error = error.localizedDescription }
                }.keyboardShortcut(.defaultAction).disabled(item.name.trimmed.isEmpty)
            }
        }.controlSize(.large).padding(30).frame(width: 460).onAppear { focus = true }
    }
}
