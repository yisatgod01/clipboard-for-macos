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
                return "(공백 텍스트)"
            }
            return raw
        case .image:
            if let w = imageWidth, let h = imageHeight, w > 0, h > 0 {
                return "이미지 · \(w) × \(h)"
            }
            return "스크린샷 / 이미지"
        }
    }

    var relativeTimeString: String {
        let seconds = Int(Date().timeIntervalSince(createdAt))
        if seconds < 10 {
            return "방금"
        } else if seconds < 60 {
            return "\(seconds)초 전"
        } else if seconds < 3600 {
            return "\(seconds / 60)분 전"
        } else if seconds < 86400 {
            return "\(seconds / 3600)시간 전"
        } else {
            return "\(seconds / 86400)일 전"
        }
    }
}
