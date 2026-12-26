import Foundation

/// Menu and screen definitions written by generation as `shell-catalog.json`.
enum ShellCatalog {
    struct Page: Decodable {
        var id: String
        var title: String
        var symbol: String
        var group: String
        var module: String
        var model: String
        var application: String?
        var roles: [String]?
    }

    struct Document: Decodable {
        var groupApplications: [String: String]
        var pages: [Page]
        var screens: [ShellScreen]
    }

    private static let document = load()

    static var groupApplications: [String: String] { document.groupApplications }

    static var menuPages: [ShellPage] {
        document.pages.map { page in
            ShellPage(
                id: page.id,
                title: page.title,
                symbol: page.symbol,
                group: page.group,
                route: .resource(module: page.module, model: page.model, title: page.title),
                application: page.application ?? "",
                roles: page.roles ?? []
            )
        }
    }

    static func screen(id: String) -> ShellScreen? {
        document.screens.first { $0.id.caseInsensitiveCompare(id) == .orderedSame }
    }

    static func screen(module: String, model: String, title: String) -> ShellScreen? {
        document.screens.first {
            $0.module.caseInsensitiveCompare(module) == .orderedSame
                && $0.model.caseInsensitiveCompare(model) == .orderedSame
                && $0.title.caseInsensitiveCompare(title) == .orderedSame
        }
    }

    private static func load() -> Document {
        let empty = Document(groupApplications: [:], pages: [], screens: [])
        guard let url = Bundle.main.url(forResource: "shell-catalog", withExtension: "json"),
              let data = try? Data(contentsOf: url),
              let decoded = try? JSONDecoder().decode(Document.self, from: data) else {
            return empty
        }
        return decoded
    }
}

struct ShellScreen: Identifiable, Decodable {
    var id: String
    var title: String
    var kind: String
    var module: String
    var moduleKebab: String
    var model: String
    var application: String
    var sort: String
    var groupBy: String
    var face: String
    var detail: String
    var titleField: String
    var subtitleField: String
    var imageField: String
    var keys: [String]
    var request: ShellRequest
    var picker: ShellPicker?
    var related: [ShellRelated]
    var actions: [ShellAction]
    var cards: [ShellCard]
    var steps: [ShellStep]

    init(from decoder: Decoder) throws {
        let node = try decoder.container(keyedBy: CodingKeys.self)
        id = try node.decode(String.self, forKey: .id)
        title = try node.decodeIfPresent(String.self, forKey: .title) ?? id
        kind = try node.decodeIfPresent(String.self, forKey: .kind) ?? "list"
        module = try node.decodeIfPresent(String.self, forKey: .module) ?? ""
        moduleKebab = try node.decodeIfPresent(String.self, forKey: .moduleKebab) ?? ""
        model = try node.decodeIfPresent(String.self, forKey: .model) ?? ""
        application = try node.decodeIfPresent(String.self, forKey: .application) ?? ""
        sort = try node.decodeIfPresent(String.self, forKey: .sort) ?? ""
        groupBy = try node.decodeIfPresent(String.self, forKey: .groupBy) ?? ""
        face = try node.decodeIfPresent(String.self, forKey: .face) ?? ""
        detail = try node.decodeIfPresent(String.self, forKey: .detail) ?? ""
        titleField = try node.decodeIfPresent(String.self, forKey: .titleField) ?? ""
        subtitleField = try node.decodeIfPresent(String.self, forKey: .subtitleField) ?? ""
        imageField = try node.decodeIfPresent(String.self, forKey: .imageField) ?? ""
        keys = try node.decodeIfPresent([String].self, forKey: .keys) ?? []
        request = try node.decodeIfPresent(ShellRequest.self, forKey: .request) ?? .empty
        picker = try node.decodeIfPresent(ShellPicker.self, forKey: .picker)
        related = try node.decodeIfPresent([ShellRelated].self, forKey: .related) ?? []
        actions = try node.decodeIfPresent([ShellAction].self, forKey: .actions) ?? []
        cards = try node.decodeIfPresent([ShellCard].self, forKey: .cards) ?? []
        steps = try node.decodeIfPresent([ShellStep].self, forKey: .steps) ?? []
    }

    private enum CodingKeys: String, CodingKey {
        case id, title, kind, module, moduleKebab, model, application, sort, groupBy, face, detail
        case titleField, subtitleField, imageField, keys, request, picker, related, actions, cards, steps
    }
}

struct ShellRequest: Decodable {
    var method: String
    var path: String
    var pathParams: [ShellPathParam]
    var page: Bool
    var pageQuery: String
    var sizeQuery: String
    var list: Bool

    static let empty = ShellRequest(method: "GET", path: "", pathParams: [], page: false, pageQuery: "", sizeQuery: "", list: false)

    init(method: String, path: String, pathParams: [ShellPathParam], page: Bool, pageQuery: String, sizeQuery: String, list: Bool) {
        self.method = method
        self.path = path
        self.pathParams = pathParams
        self.page = page
        self.pageQuery = pageQuery
        self.sizeQuery = sizeQuery
        self.list = list
    }

    init(from decoder: Decoder) throws {
        let node = try decoder.container(keyedBy: CodingKeys.self)
        method = try node.decodeIfPresent(String.self, forKey: .method) ?? "GET"
        path = try node.decodeIfPresent(String.self, forKey: .path) ?? ""
        pathParams = try node.decodeIfPresent([ShellPathParam].self, forKey: .pathParams) ?? []
        page = try node.decodeIfPresent(Bool.self, forKey: .page) ?? false
        pageQuery = try node.decodeIfPresent(String.self, forKey: .pageQuery) ?? ""
        sizeQuery = try node.decodeIfPresent(String.self, forKey: .sizeQuery) ?? ""
        list = try node.decodeIfPresent(Bool.self, forKey: .list) ?? false
    }

    private enum CodingKeys: String, CodingKey {
        case method, path, pathParams, page, pageQuery, sizeQuery, list
    }
}

struct ShellPathParam: Decodable {
    var name: String
    var source: String
    var index: Int?
    var session: String?
    var field: String?
    var choices: [String]?
}

struct ShellPicker: Decodable {
    var title: String
    var valueField: String
    var labelField: String
    var request: ShellRequest
}

struct ShellRelated: Decodable, Identifiable {
    var title: String
    var request: ShellRequest
    var id: String { title }
}

struct ShellAction: Decodable, Identifiable {
    var label: String
    var confirm: Bool
    var confirmTitle: String
    var confirmMessage: String
    var destructive: Bool
    var scan: Bool
    var into: String
    var request: ShellRequest
    var body: [String: String]
    var statusField: String
    var statusChoices: [String]
    var id: String { label }

    init(from decoder: Decoder) throws {
        let node = try decoder.container(keyedBy: CodingKeys.self)
        label = try node.decodeIfPresent(String.self, forKey: .label) ?? "Continue"
        confirm = try node.decodeIfPresent(Bool.self, forKey: .confirm) ?? false
        confirmTitle = try node.decodeIfPresent(String.self, forKey: .confirmTitle) ?? label
        confirmMessage = try node.decodeIfPresent(String.self, forKey: .confirmMessage) ?? ""
        destructive = try node.decodeIfPresent(Bool.self, forKey: .destructive) ?? false
        scan = try node.decodeIfPresent(Bool.self, forKey: .scan) ?? false
        into = try node.decodeIfPresent(String.self, forKey: .into) ?? ""
        request = try node.decodeIfPresent(ShellRequest.self, forKey: .request) ?? .empty
        body = try node.decodeIfPresent([String: String].self, forKey: .body) ?? [:]
        statusField = try node.decodeIfPresent(String.self, forKey: .statusField) ?? ""
        statusChoices = try node.decodeIfPresent([String].self, forKey: .statusChoices) ?? []
    }

    private enum CodingKeys: String, CodingKey {
        case label, confirm, confirmTitle, confirmMessage, destructive, scan, into, request, body, statusField, statusChoices
    }
}

struct ShellCard: Decodable, Identifiable {
    var title: String
    var screen: String
    var id: String { screen + title }
}

struct ShellStep: Decodable, Identifiable {
    var name: String
    var fields: [String]
    var id: String { name }
}
