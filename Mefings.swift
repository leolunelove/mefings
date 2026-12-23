import SwiftUI
import Sparkle

@main
struct Mefings: App {
    let updater = SPUStandardUpdaterController(startingUpdater: true, updaterDelegate: nil, userDriverDelegate: nil)
    @AppStorage("light") var light = false

    var body: some Scene {
        Window("mefings", id: "library") {
            Browser(light: $light)
                .preferredColorScheme(light ? .light : .dark)
                .tint(.primary)
                .frame(minWidth: 890, minHeight: 565)
        }
        .windowStyle(.hiddenTitleBar)
        .defaultSize(width: 1110, height: 700)
        .commands {
            CommandGroup(after: .appInfo) {
                Button("Check for Updates…") { updater.checkForUpdates(nil) }
            }
        }
    }
}

struct Browser: View {
    @StateObject private var store = Inventory()
    @Binding var light: Bool
    @AppStorage("grid") private var grid = false
    @State private var folder = ""
    @State private var search = ""
    @State private var searching = false
    @FocusState private var focused: Bool
    @State private var selected: UUID?
    @State private var draft: Item?
    @State private var removing: Item?
    private var background: Color { light ? Color(white: 0.982) : Color(white: 0.048) }
    private var visible: [Item] {
        store.library.items.filter { $0.matches(search.trimmed, in: folder) }
    }
    private var current: Item? { visible.first { $0.id == selected } ?? visible.first }

    func add() {
        draft = Item(location: folder.isEmpty ? store.library.lastLocation : folder)
    }

    func browse(_ path: String) {
        folder = path
        search = ""
        searching = false
        selected = nil
    }

    func move(_ ids: [String], to path: String) -> Bool {
        guard let id = ids.first,
              var item = store.library.items.first(where: { $0.id.uuidString == id }) else { return false }
        item.location = path
        do {
            try store.save(item)
            if !store.library.folders.contains(folder) { folder = "" }
            return true
        } catch { store.error = error.localizedDescription; return false }
    }

    var body: some View {
        HStack(spacing: 0) {
            sidebar.frame(width: 216).background(Color.primary.opacity(0.035))
            Divider()
            if store.library.items.isEmpty {
                VStack(spacing: 18) {
                    Image(systemName: "square.stack.3d.up.fill").font(.system(size: 42))
                    Text("Your collection").font(.title.bold())
                    Button("Add your first item", action: add).keyboardShortcut("n")
                        .buttonStyle(.borderedProminent).tint(.primary).foregroundStyle(background)
                        .controlSize(.large)
                }.frame(maxWidth: .infinity, maxHeight: .infinity)
            } else {
                results.frame(minWidth: 310, maxWidth: .infinity)
                Divider()
                Group {
                    if let item = current { detail(item).id(item.id) }
                    else { Text("No item selected").foregroundStyle(.secondary) }
                }.frame(minWidth: 320, maxWidth: .infinity, maxHeight: .infinity)
            }
        }
        .padding(.top, 20)
        .background(background.ignoresSafeArea())
        .buttonStyle(.plain)
        .sheet(item: $draft) { item in
            Editor(item: item, store: store) { saved in
                if !saved.matches("", in: folder) { folder = "" }
                search = ""
                selected = saved.id
                draft = nil
            }
        }
        .alert("Delete “\(removing?.name ?? "")”?", isPresented: Binding(get: { removing != nil }, set: { if !$0 { removing = nil } }), presenting: removing) { item in
            Button("Delete", role: .destructive) {
                do {
                    try store.save(item, deleting: true)
                    if !store.library.folders.contains(folder) { browse("") }
                } catch { store.error = error.localizedDescription }
            }
            Button("Cancel", role: .cancel) {}
        } message: { _ in Text("This removes the item and its saved photo from mefings.") }
        .alert("Library error", isPresented: Binding(get: { store.error != nil }, set: { _ in store.error = nil })) {
            Button("OK") {}
        } message: { Text(store.error ?? "") }
    }

    var sidebar: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(spacing: 9) {
                Image(systemName: "square.3.layers.3d").font(.system(size: 24, weight: .bold))
                Text("mefings").font(.system(size: 27, weight: .bold)).tracking(-1.3)
            }.padding(.horizontal, 10).frame(height: 72)
            navigation("")
            Text("Locations").foregroundStyle(.secondary).padding(.top, 28).padding(10)
            ScrollView {
                VStack(spacing: 2) {
                    ForEach(store.library.folders, id: \.self) { path in
                        navigation(path).dropDestination(for: String.self) { ids, _ in move(ids, to: path) }
                    }
                    if store.library.folders.isEmpty {
                        Text("Add a location when saving an item.").foregroundStyle(.secondary)
                            .frame(maxWidth: .infinity, alignment: .leading).padding(10)
                    }
                }
            }
            HStack {
                Button { light.toggle() } label: { Image(systemName: light ? "moon" : "sun.max") }
                    .help("Switch appearance")
                Spacer()
                Text("v" + (Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? ""))
                    .font(.caption).foregroundStyle(.secondary)
            }.padding(12)
        }.padding(.horizontal, 12)
    }

    func navigation(_ path: String) -> some View {
        Button { browse(path) } label: {
            HStack(spacing: 10) {
                Image(systemName: path.isEmpty ? "square.3.layers.3d" : "folder").frame(width: 18)
                Text(path.pathParts.last ?? "All items").lineLimit(1)
            }.font(.system(size: 15)).padding(.leading, CGFloat(min(4, max(0, path.pathParts.count - 1))) * 15)
                .frame(maxWidth: .infinity, alignment: .leading).padding(10)
                .background(Color.primary.opacity(folder == path ? 0.1 : 0), in: RoundedRectangle(cornerRadius: 8))
                .contentShape(Rectangle())
        }.help(path.isEmpty ? "All items" : path)
    }

    var results: some View {
        VStack(spacing: 0) {
            HStack(spacing: 15) {
                if searching {
                    TextField("Search", text: $search).focused($focused).textFieldStyle(.plain)
                        .onExitCommand { browse(folder) }
                } else {
                    Text(folder.pathParts.last ?? "All items").font(.system(size: 24, weight: .semibold)).lineLimit(1)
                }
                Spacer()
                Button { grid.toggle() } label: { Image(systemName: grid ? "list.bullet" : "square.grid.2x2") }
                    .help(grid ? "List view" : "Grid view")
                Button {
                    if searching { browse(folder) }
                    else { searching = true; DispatchQueue.main.async { focused = true } }
                } label: { Image(systemName: searching ? "xmark" : "magnifyingglass") }
                    .keyboardShortcut("f").help("Search")
                Button(action: add) {
                    Image(systemName: "plus").foregroundStyle(background).frame(width: 34, height: 34)
                        .background(Color.primary, in: Circle())
                }.keyboardShortcut("n").help("Add item")
            }.font(.system(size: 17)).frame(height: 72).padding(.horizontal, 22)
            ScrollViewReader { proxy in
                ScrollView {
                    if visible.isEmpty { Text("No matches").foregroundStyle(.secondary).padding() }
                    LazyVGrid(columns: [grid ? GridItem(.adaptive(minimum: 128)) : GridItem(.flexible())], spacing: 4) {
                        let active = current?.id
                        ForEach(visible) { item in
                            Button { selected = item.id } label: {
                                row(item, active: active == item.id)
                            }.draggable(item.id.uuidString)
                                .contextMenu { actions(item) }.id(item.id)
                        }
                    }.padding(.horizontal, 12).padding(.bottom)
                }.onChange(of: selected) { _, id in if let id { proxy.scrollTo(id) } }
            }
        }
    }

    func row(_ item: Item, active: Bool) -> some View {
        let layout = grid ? AnyLayout(VStackLayout(alignment: .leading)) : AnyLayout(HStackLayout(spacing: 14))
        return layout {
            Photo(image: store.image(item.photo)).frame(width: grid ? nil : 66, height: grid ? nil : 66)
            VStack(alignment: .leading, spacing: 4) {
                Text(item.name + (item.quantity > 1 ? " ×\(item.quantity)" : "")).font(.system(size: 16, weight: .medium))
                Text(item.location.isEmpty ? "No location" : item.location).foregroundStyle(.secondary)
            }.lineLimit(1)
        }.frame(maxWidth: .infinity, alignment: .leading).padding(10)
            .background(Color.primary.opacity(active ? 0.095 : 0), in: RoundedRectangle(cornerRadius: 10))
            .contentShape(Rectangle())
    }

    @ViewBuilder func actions(_ item: Item) -> some View {
        Button("Edit item…") { draft = item }
        Button("Delete item…", role: .destructive) { removing = item }
    }

    func detail(_ item: Item) -> some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 15) {
                HStack {
                    Spacer()
                    Menu { actions(item) } label: { Image(systemName: "ellipsis").font(.title2) }
                        .menuStyle(.borderlessButton).menuIndicator(.hidden).fixedSize()
                }.frame(height: 50)
                Photo(image: store.image(item.photo, large: true), detail: true)
                Text(item.name).font(.system(size: 30, weight: .semibold)).padding(.top, 4)
                if !item.location.isEmpty {
                    Button { browse(item.location); selected = item.id } label: {
                        Label(item.location, systemImage: "folder").font(.system(size: 16))
                    }
                }
                if item.quantity > 1 { Text("Quantity  \(item.quantity)") }
                Text(item.notes).font(.system(size: 15)).foregroundStyle(.secondary).textSelection(.enabled)
            }.padding(.horizontal, 26).padding(.bottom, 25)
        }
    }
}

struct Photo: View {
    let image: NSImage?
    var detail = false
    var body: some View {
        Color.primary.opacity(0.055).aspectRatio(1, contentMode: .fit).overlay {
            if let image {
                Image(nsImage: image).resizable().aspectRatio(contentMode: detail ? .fit : .fill)
            } else {
                Image(systemName: "shippingbox").font(.system(size: detail ? 56 : 24)).foregroundStyle(.secondary)
            }
        }.clipShape(RoundedRectangle(cornerRadius: detail ? 15 : 8))
    }
}
