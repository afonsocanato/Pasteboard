import SwiftUI
import Combine

final class PanelModel: ObservableObject {
    let store: ClipStore
    @Published var query = "" { didSet { selection = nil } }
    @Published var selection: UUID?

    var onPick: (ClipItem) -> Void = { _ in }
    var onClear: () -> Void = {}

    private var bag = Set<AnyCancellable>()

    init(store: ClipStore) {
        self.store = store
        store.objectWillChange.sink { [weak self] in self?.objectWillChange.send() }.store(in: &bag)
    }

    var filtered: [ClipItem] {
        let q = query.trimmingCharacters(in: .whitespacesAndNewlines)
        let base = store.items.filter {
            q.isEmpty
                || ($0.text?.localizedStandardContains(q) ?? false)
                || ($0.sourceApp?.localizedStandardContains(q) ?? false)
        }
        return base.filter(\.pinned) + base.filter { !$0.pinned }
    }

    var selectedID: UUID? { selection ?? filtered.first?.id }

    func move(_ delta: Int) {
        let list = filtered
        guard !list.isEmpty else { return }
        let cur = list.firstIndex { $0.id == selectedID } ?? 0
        selection = list[max(0, min(list.count - 1, cur + delta))].id
    }

    func deleteSelected() {
        guard let id = selectedID else { return }
        let list = filtered
        if let i = list.firstIndex(where: { $0.id == id }) {
            selection = list.indices.contains(i + 1) ? list[i + 1].id : (i > 0 ? list[i - 1].id : nil)
        }
        store.remove(id)
    }
}

/// Invisible view that drags the window when pressed (header/footer only, so rows stay clickable).
struct DragArea: NSViewRepresentable {
    final class V: NSView {
        override func mouseDown(with event: NSEvent) { window?.performDrag(with: event) }
    }
    func makeNSView(context: Context) -> NSView { V() }
    func updateNSView(_ nsView: NSView, context: Context) {}
}

struct PanelView: View {
    @ObservedObject var model: PanelModel
    @FocusState private var focused: Bool

    var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: 8) {
                Image(systemName: "magnifyingglass").foregroundStyle(.secondary)
                TextField("Pesquisar no histórico…", text: $model.query)
                    .textFieldStyle(.plain)
                    .font(.system(size: 14))
                    .focused($focused)
                Button { model.onClear() } label: {
                    Image(systemName: "trash")
                }
                .buttonStyle(.borderless)
                .help("Limpar histórico")
            }
            .padding(.horizontal, 10).padding(.vertical, 8)
            .background(DragArea())

            Divider()

            let list = model.filtered
            if list.isEmpty {
                Spacer()
                VStack(spacing: 6) {
                    Image(systemName: "doc.on.clipboard").font(.system(size: 30)).foregroundStyle(.tertiary)
                    Text(model.query.isEmpty ? "Histórico vazio" : "Sem resultados")
                        .foregroundStyle(.secondary)
                }
                Spacer()
            } else {
                ScrollViewReader { proxy in
                    ScrollView {
                        LazyVStack(spacing: 2) {
                            ForEach(Array(list.enumerated()), id: \.element.id) { idx, item in
                                RowView(item: item, index: idx, selected: item.id == model.selectedID,
                                        store: model.store)
                                    .id(item.id)
                                    .contentShape(Rectangle())
                                    .onTapGesture { model.onPick(item) }
                            }
                        }
                        .padding(6)
                    }
                    .onChange(of: model.selection) { _, new in
                        if let new { proxy.scrollTo(new) }
                    }
                }
            }

            Divider()
            HStack(spacing: 14) {
                Spacer()
                Text("\(list.count)")
            }
            .font(.system(size: 10))
            .foregroundStyle(.secondary)
            .padding(.horizontal, 10)
            .padding(.vertical, 5)
            .background(DragArea())
        }
        .frame(width: 290, height: 320)
        .background(.regularMaterial)
        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 12, style: .continuous).strokeBorder(.separator))
        .onAppear { focused = true }
    }
}

struct RowView: View {
    let item: ClipItem
    let index: Int
    let selected: Bool
    let store: ClipStore
    @State private var hovering = false

    var body: some View {
        HStack(spacing: 8) {
            if item.kind == .image, let img = store.image(for: item) {
                Image(nsImage: img)
                    .resizable().scaledToFill()
                    .frame(width: 28, height: 28)
                    .clipShape(RoundedRectangle(cornerRadius: 5))
            } else {
                Image(systemName: "text.alignleft")
                    .frame(width: 28, height: 28)
                    .foregroundStyle(.secondary)
            }
            VStack(alignment: .leading, spacing: 2) {
                Text(preview).font(.system(size: 12)).lineLimit(1).truncationMode(.tail)
                Text(meta).font(.system(size: 10)).foregroundStyle(.secondary)
            }
            Spacer(minLength: 4)
            if item.pinned { Image(systemName: "pin.fill").font(.caption).foregroundStyle(.orange) }
        }
        .padding(.horizontal, 7)
        .padding(.vertical, 4)
        .background(selected || hovering ? Color.accentColor.opacity(hovering ? 0.35 : 0.25) : .clear)
        .onHover { inside in
            hovering = inside
            if inside { NSCursor.pointingHand.push() } else { NSCursor.pop() }
        }
        .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
    }

    private var preview: String {
        if item.kind == .image { return "Imagem" }
        let t = (item.text ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
        let collapsed = t.split(whereSeparator: \.isNewline).prefix(2).joined(separator: " ")
        return String(collapsed.prefix(220))
    }

    private var meta: String {
        let rel = RelativeDateTimeFormatter()
        rel.locale = Locale(identifier: "pt_PT")
        rel.unitsStyle = .short
        let when = rel.localizedString(for: item.date, relativeTo: Date())
        return [item.sourceApp, when].compactMap { $0 }.joined(separator: " · ")
    }
}
