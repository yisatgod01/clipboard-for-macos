import Cocoa

enum ClipboardItemKind: String, Codable {
    case text
    case image
}

struct ClipboardItem: Codable, Equatable {
    let id: UUID
    let kind: ClipboardItemKind
    let text: String?
    let imageFileName: String?
    let imageWidth: Int?
    let imageHeight: Int?
    let contentHash: String
    var createdAt: Date
    var isPinned: Bool

    init(
        id: UUID = UUID(),
        kind: ClipboardItemKind,
        text: String? = nil,
        imageFileName: String? = nil,
        imageWidth: Int? = nil,
        imageHeight: Int? = nil,
        contentHash: String,
        createdAt: Date = Date(),
        isPinned: Bool = false
    ) {
        self.id = id
        self.kind = kind
        self.text = text
        self.imageFileName = imageFileName
        self.imageWidth = imageWidth
        self.imageHeight = imageHeight
        self.contentHash = contentHash
        self.createdAt = createdAt
        self.isPinned = isPinned
    }

    var previewText: String {
        switch kind {
        case .text:
            let raw = (text ?? "")
                .replacingOccurrences(of: "\r\n", with: "\n")
                .trimmingCharacters(in: .whitespacesAndNewlines)
            if raw.isEmpty {
                return L10n.emptyTextPreview
            }
            return raw
        case .image:
            if let w = imageWidth, let h = imageHeight, w > 0, h > 0 {
                return L10n.imageDimensions(w, h)
            }
            return L10n.screenshotPreview
        }
    }

    var relativeTimeString: String {
        let seconds = Int(Date().timeIntervalSince(createdAt))
        return L10n.relativeTime(seconds: seconds)
    }
}
