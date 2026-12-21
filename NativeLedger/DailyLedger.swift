import SwiftUI
import UniformTypeIdentifiers

extension UTType {
    static let dailyLedger = UTType(exportedAs: "org.dailyledger.document", conformingTo: .json)
}

struct LedgerEntry: Codable, Identifiable {
    var id = UUID().uuidString
    var type = "expense"
    var cents = 0
    var date = LedgerData.dateString(Date())
    var category = "食物"
    var note = ""
    var order = Int(Date().timeIntervalSince1970 * 1000)
}

enum LedgerData {
    static let expenses = ["食物", "購物", "生活用品", "醫療", "交通", "住房", "娛樂", "教育", "其他支出"]
    static let incomes = ["薪資", "獎金", "投資", "兼職", "其他收入"]
    static func categories(_ type: String) -> [String] { type == "income" ? incomes : expenses }
    static func money(_ cents: Int) -> String {
        "NT$ " + (Double(cents) / 100).formatted(.number.precision(.fractionLength(0...2)))
    }
    static func formatter() -> DateFormatter {
        let f = DateFormatter()
        f.locale = Locale(identifier: "en_US_POSIX")
        f.calendar = Calendar(identifier: .gregorian)
        f.dateFormat = "yyyy-MM-dd"
        f.isLenient = false
        return f
    }
    static func dateString(_ date: Date) -> String { formatter().string(from: date) }
    static func valid(_ entry: LedgerEntry) -> Bool {
        guard !entry.id.isEmpty, ["income", "expense"].contains(entry.type),
              categories(entry.type).contains(entry.category),
              entry.cents > 0, entry.cents <= 100_000_000_000,
              entry.note.count <= 120, let date = formatter().date(from: entry.date),
              dateString(date) == entry.date else { return false }
        return true
    }
}

struct LedgerDocument: FileDocument, Codable {
    static var readableContentTypes: [UTType] { [.dailyLedger] }
    var version = 1
    var records: [LedgerEntry] = []
    init() {}
    init(configuration: ReadConfiguration) throws {
        guard let data = configuration.file.regularFileContents else {
            throw CocoaError(.fileReadCorruptFile)
        }
        self = try JSONDecoder().decode(Self.self, from: data)
        guard version == 1, records.allSatisfy(LedgerData.valid),
              Set(records.map(\.id)).count == records.count else {
            throw CocoaError(.fileReadCorruptFile)
        }
    }
    func fileWrapper(configuration: WriteConfiguration) throws -> FileWrapper {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        return FileWrapper(regularFileWithContents: try encoder.encode(self))
    }
}

@main
struct DailyLedgerApp: App {
    var body: some Scene {
        DocumentGroup(newDocument: LedgerDocument()) { file in
            LedgerView(document: file.$document)
        }
    }
}

struct LedgerView: View {
    init(document: Binding<LedgerDocument>) { _document = document }
    @Binding var document: LedgerDocument
    @State private var month = "all"
    @State private var editing: LedgerEntry?
    @State private var importing = false
    @State private var message = ""
    @State private var showMessage = false
    private var months: [String] { Set(document.records.map { String($0.date.prefix(7)) }).sorted(by: >) }
    private var visible: [LedgerEntry] {
        document.records.filter { month == "all" || $0.date.hasPrefix(month) }
            .sorted { $0.date == $1.date ? $0.order > $1.order : $0.date > $1.date }
    }
    private var income: Int { visible.filter { $0.type == "income" }.reduce(0) { $0 + $1.cents } }
    private var expense: Int { visible.filter { $0.type == "expense" }.reduce(0) { $0 + $1.cents } }
    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    HStack {
                        Text("收支總覽").font(.largeTitle.bold())
                        Spacer()
                        Button {
                            editing = LedgerEntry()
                        } label: {
                            Label("新增紀錄", systemImage: "plus.circle.fill")
                        }
                        .buttonStyle(.borderedProminent)
                        .controlSize(.large)
                    }
                    Picker("統計期間", selection: $month) {
                        Text("全部紀錄").tag("all")
                        ForEach(months, id: \.self) { Text($0).tag($0) }
                    }.pickerStyle(.menu)
                    VStack(alignment: .leading, spacing: 8) {
                        Label("剩餘金額", systemImage: "wallet.pass")
                        Text(LedgerData.money(income - expense))
                            .font(.system(size: 38, weight: .bold, design: .rounded))
                        Text("收入減去支出").font(.caption)
                    }
                    .foregroundStyle(.white)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(24)
                    .background(Color(red: 0.09, green: 0.38, blue: 0.30), in: RoundedRectangle(cornerRadius: 20))
                    HStack {
                        metric("總收入", income, .green)
                        metric("總花費", expense, .orange)
                    }
                    Text("交易紀錄").font(.title2.bold())
                    if visible.isEmpty {
                        Text("目前沒有紀錄").foregroundStyle(.secondary).padding()
                    }
                    ForEach(visible) { entry in
                        Button { editing = entry } label: {
                            HStack {
                                VStack(alignment: .leading, spacing: 4) {
                                    Text(entry.category).font(.headline)
                                    Text(entry.date + (entry.note.isEmpty ? "" : " · " + entry.note))
                                        .font(.caption).foregroundStyle(.secondary)
                                }
                                Spacer()
                                Text((entry.type == "income" ? "+" : "−") + LedgerData.money(entry.cents))
                                    .foregroundStyle(entry.type == "income" ? Color.green : Color.orange)
                            }
                            .padding(14)
                            .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 12))
                        }.buttonStyle(.plain)
                            .help("點選以編輯紀錄")
                    }
                }
                .padding(22)
                .frame(maxWidth: 760)
                .frame(maxWidth: .infinity)
            }
            .navigationTitle("日常帳本")
            .toolbar {
                ToolbarItem(placement: .primaryAction) {
                    Button("新增", systemImage: "plus") { editing = LedgerEntry() }
                }
                ToolbarItem(placement: .automatic) {
                    Button("匯入網頁備份", systemImage: "square.and.arrow.down") { importing = true }
                }
            }
            .sheet(item: $editing) { entry in
                EntryEditor(entry: entry, isExisting: document.records.contains { $0.id == entry.id }) { updated in
                    if let index = document.records.firstIndex(where: { $0.id == entry.id }) {
                        document.records[index] = updated
                    } else {
                        document.records.append(updated)
                    }
                    month = "all"
                } onDelete: {
                    document.records.removeAll { $0.id == entry.id }
                }
            }
            .fileImporter(isPresented: $importing, allowedContentTypes: [.json, .dailyLedger]) { result in
                do {
                    let url = try result.get()
                    let accessed = url.startAccessingSecurityScopedResource()
                    defer { if accessed { url.stopAccessingSecurityScopedResource() } }
                    let backup = try JSONDecoder().decode(LedgerDocument.self, from: Data(contentsOf: url))
                    guard backup.version == 1 else { throw CocoaError(.fileReadCorruptFile) }
                    var known = Set(document.records.map(\.id))
                    var added = 0
                    for entry in backup.records where LedgerData.valid(entry) && !known.contains(entry.id) {
                        document.records.append(entry)
                        known.insert(entry.id)
                        added += 1
                    }
                    message = "已匯入 \(added) 筆新紀錄，重複或無效紀錄已略過。"
                } catch {
                    message = "匯入失敗：\(error.localizedDescription)"
                }
                showMessage = true
            }
            .alert("備份匯入", isPresented: $showMessage) { Button("好", role: .cancel) {} } message: { Text(message) }
        }
    }
    private func metric(_ title: String, _ amount: Int, _ color: Color) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(title).font(.subheadline).foregroundStyle(color)
            Text(LedgerData.money(amount)).font(.title3.bold()).minimumScaleFactor(0.6)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(14)
        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 14))
    }
}

struct EntryEditor: View {
    init(entry: LedgerEntry, isExisting: Bool, onSave: @escaping (LedgerEntry) -> Void, onDelete: @escaping () -> Void) {
        self.entry = entry
        self.isExisting = isExisting
        self.onSave = onSave
        self.onDelete = onDelete
    }
    @Environment(\.dismiss) private var dismiss
    var entry: LedgerEntry
    var isExisting: Bool
    var onSave: (LedgerEntry) -> Void
    var onDelete: () -> Void
    @State private var date = Date()
    @State private var kind = "expense"
    @State private var category = "食物"
    @State private var amount = ""
    @State private var note = ""
    @State private var deleting = false
    @State private var error = ""
    var body: some View {
        NavigationStack {
            Form {
                Picker("類型", selection: $kind) {
                    Text("支出").tag("expense")
                    Text("收入").tag("income")
                }.pickerStyle(.segmented)
                    .onChange(of: kind) { _, new in
                        if !LedgerData.categories(new).contains(category) { category = LedgerData.categories(new)[0] }
                    }
                TextField("金額（NT$）", text: $amount)
                DatePicker("日期", selection: $date, displayedComponents: .date)
                Picker("類別", selection: $category) {
                    ForEach(LedgerData.categories(kind), id: \.self) { Text($0).tag($0) }
                }
                TextField("備註", text: $note)
                if !error.isEmpty { Text(error).foregroundStyle(.red) }
                if isExisting {
                    Button("刪除紀錄", role: .destructive) { deleting = true }
                }
            }
            .formStyle(.grouped)
            .navigationTitle(isExisting ? "編輯紀錄" : "新增紀錄")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("取消") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) { Button("儲存") { save() } }
            }
            .confirmationDialog("確定刪除此紀錄？", isPresented: $deleting) {
                Button("刪除", role: .destructive) { onDelete(); dismiss() }
            }
            .onAppear {
                kind = entry.type
                category = entry.category
                if isExisting {
                    date = LedgerData.formatter().date(from: entry.date) ?? Date()
                    amount = String(format: "%.2f", Double(entry.cents) / 100)
                    note = entry.note
                }
            }
        }.frame(minWidth: 300, minHeight: 360)
    }
    private func save() {
        guard let value = Double(amount), value.isFinite, value > 0, value <= 1_000_000_000 else {
            error = "請輸入有效金額。"
            return
        }
        var updated = entry
        updated.type = kind
        updated.category = category
        updated.date = LedgerData.dateString(date)
        updated.cents = Int((value * 100).rounded())
        updated.note = String(note.prefix(120))
        guard LedgerData.valid(updated) else { error = "請檢查金額與類別。"; return }
        onSave(updated)
        dismiss()
    }
}
