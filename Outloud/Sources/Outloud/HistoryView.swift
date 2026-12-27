import OutloudCore
import SwiftUI

struct HistoryView: View {
    @ObservedObject var history: HistoryStore
    @AppStorage("historyShowsRaw") private var showsRaw = false
    @State private var search = ""
    @State private var confirmsClear = false

    private var days: [(day: Date, entries: [HistoryEntry])] {
        let matching = history.entries.reversed().filter {
            search.isEmpty || $0.raw.localizedCaseInsensitiveContains(search) || $0.pasted.localizedCaseInsensitiveContains(search)
        }
        return Dictionary(grouping: matching) { Calendar.current.startOfDay(for: $0.date) }
            .sorted { $0.key > $1.key }
            .map { ($0.key, $0.value) }
    }

    var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: 14) {
                TextField("Search", text: $search).textFieldStyle(.roundedBorder).frame(maxWidth: 220)
                Spacer()
                Toggle("Show raw", isOn: $showsRaw)
                    .toggleStyle(.switch)
                    .controlSize(.mini)
                    .help("Switch between what was pasted and the original transcript before cleanup")
                Button("Clear…") { confirmsClear = true }.disabled(history.entries.isEmpty)
            }
            .padding(12)
            Divider()
            if let problem = history.problem {
                Text(problem).font(.callout).foregroundStyle(.red).padding(8)
            }
            if days.isEmpty {
                Text(search.isEmpty ? "Hold fn and speak. Everything you dictate shows up here." : "No matches")
                    .foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else {
                list
            }
        }
        .frame(minWidth: 440, minHeight: 320)
        .confirmationDialog("Delete all history?", isPresented: $confirmsClear) {
            Button("Delete All", role: .destructive, action: history.clear)
        } message: {
            Text("This can't be undone.")
        }
    }

    private var list: some View {
        ScrollView {
            LazyVStack(alignment: .leading, spacing: 0) {
                ForEach(days, id: \.day) { day in
                    Text(day.day, format: .dateTime.weekday(.wide).day().month(.wide).year())
                        .font(.subheadline.bold())
                        .foregroundStyle(.secondary)
                        .padding(.horizontal, 16)
                        .padding(.top, 16)
                        .padding(.bottom, 4)
                    ForEach(day.entries) { entry in
                        HistoryRow(entry: entry, showsRaw: showsRaw) { history.delete(entry) }
                        Divider().padding(.leading, 16)
                    }
                }
            }
        }
    }
}

private struct HistoryRow: View {
    let entry: HistoryEntry
    let showsRaw: Bool
    let delete: () -> Void
    @State private var justCopied = false

    private var text: String { showsRaw ? entry.raw : entry.pasted }

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            VStack(alignment: .leading, spacing: 4) {
                Text(text).textSelection(.enabled).fixedSize(horizontal: false, vertical: true)
                HStack(spacing: 8) {
                    Text(entry.date, format: .dateTime.hour().minute())
                    if let app = entry.app { Text(app) }
                    if entry.cleaned == nil {
                        Text(entry.cleanupProblem.map { "Not cleaned: \($0)" } ?? "Cleanup was off")
                    }
                }
                .font(.caption)
                .foregroundStyle(.secondary)
            }
            Spacer(minLength: 0)
            Button(action: copy) { Image(systemName: justCopied ? "checkmark" : "doc.on.doc") }
                .buttonStyle(.borderless)
                .help("Copy")
                .accessibilityLabel("Copy")
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 10)
        .contentShape(Rectangle())
        .contextMenu {
            Button("Copy", action: copy)
            Button("Delete", role: .destructive, action: delete)
        }
    }

    private func copy() {
        NSPasteboard.general.clearContents()
        NSPasteboard.general.setString(text, forType: .string)
        justCopied = true
        Task {
            try? await Task.sleep(nanoseconds: 1_200_000_000)
            justCopied = false
        }
    }
}
