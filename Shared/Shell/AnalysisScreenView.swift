import SwiftUI

/// One screen for every analysis page. The catalog names the request, the keys, and the actions.
struct AnalysisScreenView: View {
    let screen: ShellScreen
    var keys: [String] = []

    @Environment(SessionStore.self) private var session
    @Environment(PortalToast.self) private var toast
    @State private var rows: [GatewayRow] = []
    @State private var row: GatewayRow?
    @State private var related: [String: [GatewayRow]] = [:]
    @State private var pageNumber = 1
    @State private var search = ""
    @State private var loading = true
    @State private var failure: String?
    @State private var pickerOptions: [(id: Int32, label: String)] = []
    @State private var selectedFilter: Int32?
    @State private var optionsLoading = false
    @State private var choices: [String: String] = [:]
    @State private var pendingAction: ShellAction?
    @State private var confirmAction: ShellAction?
    @State private var scanAction: ShellAction?
    @State private var statusAction: ShellAction?
    @State private var step = 0
    @State private var draft: [String: String] = [:]
    @State private var busy = false
    @State private var keysBuffer: [String] = []
    @State private var actionRecord: GatewayRow?

    private var isRecord: Bool { screen.kind == "detail" || (!screen.request.list && screen.kind != "wizard" && screen.kind != "form" && screen.kind != "dashboard") }
    private var showsGrid: Bool { screen.kind == "feed" || screen.face.caseInsensitiveCompare("storefront") == .orderedSame }

    var body: some View {
        Group {
            if screen.kind == "dashboard" {
                dashboard
            } else if screen.kind == "wizard" || screen.kind == "form" {
                wizard
            } else if loading, rows.isEmpty, row == nil, failure == nil {
                LoadingState()
            } else if let failure, rows.isEmpty, row == nil {
                ErrorState(message: failure, retry: { Task { await load() } })
            } else if isRecord {
                record
            } else {
                list
            }
        }
        .navigationTitle(screen.title)
        .navigationBarTitleDisplayMode(isRecord || screen.kind == "wizard" ? .inline : .large)
        .portalShellChrome()
        .task { await load() }
        .alert(confirmAction?.confirmTitle ?? "Continue?", isPresented: Binding(
            get: { confirmAction != nil },
            set: { if !$0 { confirmAction = nil } }
        )) {
            Button(confirmAction?.label ?? "Continue", role: confirmAction?.destructive == true ? .destructive : nil) {
                if let action = confirmAction {
                    confirmAction = nil
                    Task { await run(action) }
                }
            }
            Button("Keep", role: .cancel) { confirmAction = nil }
        } message: {
            Text(confirmAction?.confirmMessage ?? "")
        }
        .sheet(item: $scanAction) { action in
            CodeScanSheet { code in
                scanAction = nil
                let next = action
                if !action.into.isEmpty { draft[action.into] = code }
                if next.confirm { confirmAction = next } else { Task { await run(next) } }
            }
        }
        .sheet(item: $statusAction) { action in
            NavigationStack {
                List(action.statusChoices, id: \.self) { value in
                    Button(value) {
                        draft[action.statusField] = value
                        statusAction = nil
                        if action.confirm { confirmAction = action } else { Task { await run(action) } }
                    }
                }
                .navigationTitle("New status")
            }
            .presentationDetents([.medium])
        }
    }

    private var list: some View {
        ScreenCanvas {
            ScrollView {
                VStack(alignment: .leading, spacing: 12) {
                    if !choiceParams.isEmpty {
                        ForEach(choiceParams, id: \.name) { param in
                            Picker(choiceLabel(choices[param.name] ?? param.choices?.first ?? param.name), selection: choiceBinding(param)) {
                                ForEach(param.choices ?? [], id: \.self) { value in
                                    Text(choiceLabel(value)).tag(value)
                                }
                            }
                            .pickerStyle(.menu)
                        }
                    }
                    if screen.picker != nil {
                        PortalLookupCombo(
                            title: screen.picker?.title ?? "Filter",
                            options: pickerOptions,
                            selection: $selectedFilter,
                            isLoadingOptions: optionsLoading,
                            isRefreshing: loading
                        )
                        .onChange(of: selectedFilter) { _, _ in Task { await load() } }
                    }
                    if !showsGrid {
                        PortalSearchField(text: $search)
                        Text(rows.isEmpty ? "No records" : "\(shown.count) records")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                    if shown.isEmpty {
                        EmptyState(title: showsGrid ? "Nothing featured" : "No records", actionTitle: "Try again") { Task { await load() } }
                    } else if showsGrid {
                        LazyVGrid(columns: [GridItem(.adaptive(minimum: 220), spacing: 16)], spacing: 16) {
                            ForEach(shown) { item in rowLink(item, card: true) }
                        }
                    } else if !screen.groupBy.isEmpty {
                        ForEach(sections, id: \.name) { section in
                            Text(section.name.isEmpty ? "Other" : section.name)
                                .font(.headline)
                            ForEach(section.rows) { item in rowLink(item, card: false) }
                        }
                    } else {
                        ForEach(shown) { item in rowLink(item, card: false) }
                    }
                }
                .padding(ShellMetrics.screenPadding)
            }
        }
        .navigationDestination(for: GatewayRow.self) { item in
            rowRecord(item)
        }
    }

    private func rowLink(_ item: GatewayRow, card: Bool) -> some View {
        let label = card
            ? AnyView(ProductCardLabel(imageURL: item.image, title: item.title, price: item.subtitle))
            : AnyView(RecordListRow(row: item))
        return VStack(alignment: .leading, spacing: 8) {
            if screen.detail.isEmpty {
                NavigationLink(value: item) { label }
                    .buttonStyle(.plain)
            } else {
                NavigationLink(value: QcScreenRoute(name: screen.detail, keys: item.keys)) { label }
                    .buttonStyle(.plain)
                if !screen.actions.isEmpty {
                    actionBar(screen.actions, keys: item.keys, record: item)
                }
            }
        }
    }

    private func rowRecord(_ item: GatewayRow) -> some View {
        ScreenCanvas {
            ScrollView {
                VStack(alignment: .leading, spacing: 28) {
                    PortalRecordHeader(title: item.title, subtitle: item.subtitle, image: item.image)
                    PortalValueList(values: item.fields)
                    if !screen.actions.isEmpty {
                        actionBar(screen.actions, keys: item.keys, record: item)
                    }
                }
                .padding(ShellMetrics.screenPadding)
                .padding(.bottom, 28)
            }
        }
        .navigationTitle(item.title)
        .navigationBarTitleDisplayMode(.inline)
        .portalShellChrome()
    }

    private var record: some View {
        ScreenCanvas {
            ScrollView {
                VStack(alignment: .leading, spacing: 28) {
                    if let row {
                        PortalRecordHeader(title: row.title, subtitle: row.subtitle, image: row.image)
                        PortalValueList(values: row.fields)
                        ForEach(screen.related) { item in
                            PortalRelatedSection(title: item.title, rows: related[item.title] ?? [], linksRows: false) { _ in EmptyView() }
                        }
                        if !screen.actions.isEmpty {
                            actionBar(screen.actions, keys: keys, record: row)
                        }
                    }
                }
                .padding(ShellMetrics.screenPadding)
                .padding(.bottom, 28)
            }
        }
    }

    private var dashboard: some View {
        ScreenCanvas {
            ScrollView {
                VStack(spacing: 12) {
                    ForEach(screen.cards) { card in
                        NavigationLink(value: QcScreenRoute(name: card.screen, keys: [])) {
                            HStack {
                                Text(card.title).font(.body.weight(.semibold))
                                Spacer()
                                Image(systemName: "chevron.right")
                            }
                            .padding(16)
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(ShellMetrics.screenPadding)
            }
        }
    }

    private var wizard: some View {
        let steps = screen.steps.isEmpty ? [ShellStep(name: screen.title, fields: [])] : screen.steps
        let current = steps[min(step, steps.count - 1)]
        return ScreenCanvas {
            VStack(alignment: .leading, spacing: 16) {
                Text(current.name).font(.title3.weight(.semibold))
                ForEach(current.fields, id: \.self) { field in
                    TextField(field, text: binding(field))
                        .textFieldStyle(.roundedBorder)
                }
                if let failure { Text(failure).font(.footnote).foregroundStyle(.red) }
                HStack {
                    if step > 0 { Button("Back") { step -= 1 } }
                    Spacer()
                    if step < steps.count - 1 {
                        Button("Next") { step += 1 }
                    } else {
                        Button(busy ? "Saving" : "Save") { Task { await saveWizard() } }
                            .disabled(busy)
                    }
                }
            }
            .padding(ShellMetrics.screenPadding)
        }
    }

    private func actionBar(_ actions: [ShellAction], keys: [String], record: GatewayRow?) -> some View {
        PortalDetailActionBar(
            items: actions.map { action in
                .init(id: action.label, title: action.label, destructive: action.destructive) {
                    begin(action, keys: keys, record: record)
                }
            },
            busy: busy
        )
    }

    private func begin(_ action: ShellAction, keys: [String], record: GatewayRow?) {
        pendingAction = action
        self.keysBuffer = keys
        self.actionRecord = record
        if action.scan {
            scanAction = action
        } else if !action.statusChoices.isEmpty {
            statusAction = action
        } else if action.confirm {
            confirmAction = action
        } else {
            Task { await run(action) }
        }
    }

    private var shown: [GatewayRow] {
        let needle = search.trimmingCharacters(in: .whitespacesAndNewlines)
        let filtered = needle.isEmpty ? rows : rows.filter {
            $0.title.localizedStandardContains(needle)
                || $0.subtitle.localizedStandardContains(needle)
                || $0.fields.contains { $0.text.localizedStandardContains(needle) }
        }
        guard !screen.sort.isEmpty else { return filtered }
        return filtered.sorted {
            column($0, screen.sort).localizedStandardCompare(column($1, screen.sort)) == .orderedAscending
        }
    }

    private var sections: [(name: String, rows: [GatewayRow])] {
        let groups = Dictionary(grouping: shown) { column($0, screen.groupBy) }
        return groups.keys.sorted().map { (name: $0, rows: groups[$0] ?? []) }
    }

    private func column(_ row: GatewayRow, _ id: String) -> String {
        row.fields.first { $0.id.compare(id, options: [.caseInsensitive]) == .orderedSame }?.text ?? ""
    }

    private func binding(_ field: String) -> Binding<String> {
        Binding(get: { draft[field] ?? "" }, set: { draft[field] = $0 })
    }

    private var choiceParams: [ShellPathParam] {
        screen.request.pathParams.filter { $0.source == "choice" && !($0.choices ?? []).isEmpty }
    }

    private func choiceBinding(_ param: ShellPathParam) -> Binding<String> {
        Binding(
            get: { choices[param.name] ?? param.choices?.first ?? "" },
            set: { newValue in
                choices[param.name] = newValue
                Task { await load() }
            }
        )
    }

    private func choiceLabel(_ value: String) -> String {
        var result = ""
        for character in value {
            if character.isUppercase, let last = result.last, last.isLetter { result.append(" ") }
            result.append(character)
        }
        return result
    }

    private func prepareChoices() {
        for param in choiceParams where choices[param.name] == nil {
            choices[param.name] = param.choices?.first ?? ""
        }
    }

    private func load() async {
        prepareChoices()
        if screen.kind == "dashboard" || screen.kind == "wizard" || screen.kind == "form" {
            loading = false
            return
        }
        if let picker = screen.picker, pickerOptions.isEmpty {
            await loadOptions(picker)
        }
        loading = true
        failure = nil
        do {
            let data = try await session.pathData(resolved(screen.request, keys: keys, record: nil))
            let loaded = styled(GatewayRows.decode(data).rows, keyFields: screen.keys)
            if isRecord {
                row = loaded.first
                if let row {
                    await loadRelated(row)
                } else {
                    failure = "This record could not be opened."
                }
            } else {
                rows = loaded
            }
            loading = false
        } catch {
            failure = PortalErrors.record(error)
            loading = false
        }
    }

    private func loadRelated(_ record: GatewayRow) async {
        var next: [String: [GatewayRow]] = [:]
        for item in screen.related {
            guard let data = try? await session.pathData(resolved(item.request, keys: keys, record: record)) else { continue }
            next[item.title] = styled(GatewayRows.decode(data).rows, keyFields: [])
        }
        related = next
    }

    private func loadOptions(_ picker: ShellPicker) async {
        optionsLoading = true
        defer { optionsLoading = false }
        guard let data = try? await session.pathData(resolved(picker.request, keys: [], record: nil)) else { return }
        let rows = GatewayRows.decode(data).rows
        pickerOptions = rows.compactMap { row in
            let raw = column(row, picker.valueField)
            guard let id = Int32(raw) else { return nil }
            let label = column(row, picker.labelField)
            return (id, label.isEmpty ? raw : label)
        }
        if selectedFilter == nil { selectedFilter = pickerOptions.first?.id }
    }

    private func run(_ action: ShellAction) async {
        let used = keysBuffer.isEmpty ? keys : keysBuffer
        let record = actionRecord
        busy = true
        defer { busy = false }
        do {
            var body = action.body
            if !action.into.isEmpty, let scanned = draft[action.into] { body[action.into] = scanned }
            if !action.statusField.isEmpty, let status = draft[action.statusField] { body[action.statusField] = status }
            _ = try await session.pathJSON(resolved(action.request, keys: used, record: record), method: action.request.method, body: jsonBody(body))
            toast.show("\(action.label) done")
            await load()
        } catch {
            failure = PortalErrors.record(error)
        }
    }

    private func saveWizard() async {
        busy = true
        defer { busy = false }
        do {
            _ = try await session.pathJSON(resolved(screen.request, keys: keys, record: row), method: screen.request.method, body: jsonBody(draft))
            toast.show("Saved")
        } catch {
            failure = PortalErrors.record(error)
        }
    }

    private func resolved(_ request: ShellRequest, keys: [String], record: GatewayRow?) -> String {
        var path = request.path
        for param in request.pathParams {
            let raw: String
            switch param.source {
            case "session":
                raw = sessionValue(param.session ?? "customerId")
            case "picker":
                raw = selectedFilter.map(String.init) ?? ""
            case "choice":
                raw = choices[param.name] ?? param.choices?.first ?? ""
            case "field":
                raw = record.map { column($0, param.field ?? "") } ?? ""
            default:
                let index = param.index ?? 0
                let fromKey = keys.indices.contains(index) ? keys[index] : ""
                if param.name.lowercased().hasSuffix("id"), let record {
                    let idText = column(record, "id")
                    raw = idText.isEmpty ? fromKey : idText
                } else {
                    raw = fromKey
                }
            }
            let encoded = raw.addingPercentEncoding(withAllowedCharacters: .urlPathAllowed) ?? raw
            path = path.replacingOccurrences(of: "{\(param.name)}", with: encoded)
        }
        guard request.page, !request.pageQuery.isEmpty else { return path }
        let size = request.sizeQuery.isEmpty ? "" : "&\(request.sizeQuery)=\(ShellMetrics.listPageSize)"
        let joiner = path.contains("?") ? "&" : "?"
        return path + "\(joiner)\(request.pageQuery)=\(pageNumber)\(size)"
    }

    private func jsonBody(_ fields: [String: String]) -> [String: Any] {
        var body: [String: Any] = [:]
        for (key, value) in fields {
            if let number = Int(value) { body[key] = number }
            else if let number = Double(value) { body[key] = number }
            else { body[key] = value }
        }
        return body
    }

    private func sessionValue(_ slot: String) -> String {
        switch slot {
        case "sellerId": return String(session.sellerId)
        default: return String(session.customerId)
        }
    }

    private func styled(_ rows: [GatewayRow], keyFields: [String]) -> [GatewayRow] {
        rows.map { item in
            let keys = keyFields.isEmpty ? item.keys : keyFields.map { column(item, $0) }
            let title = screen.titleField.isEmpty ? item.title : (column(item, screen.titleField).isEmpty ? item.title : column(item, screen.titleField))
            let subtitle = screen.subtitleField.isEmpty ? item.subtitle : column(item, screen.subtitleField)
            let image = screen.imageField.isEmpty ? item.image : column(item, screen.imageField)
            return GatewayRow(
                id: keys.isEmpty ? item.id : keys.joined(separator: "|"),
                recordId: item.recordId,
                keys: keys,
                title: title,
                subtitle: subtitle,
                image: image.flatMap { remoteMediaURL($0) == nil ? item.image : $0 },
                fields: item.fields
            )
        }
    }
}
