import Foundation
import Quartz
import UniformTypeIdentifiers

class PreviewProvider: QLPreviewProvider, QLPreviewingController {

    private static let maxFileSize = 10 * 1024 * 1024 // 10 MB

    func providePreview(for request: QLFilePreviewRequest, completionHandler handler: @escaping (QLPreviewReply?, (any Error)?) -> Void) {
        do {
            let data = try Data(contentsOf: request.fileURL)

            guard data.count <= Self.maxFileSize else {
                handler(nil, PreviewError.fileTooLarge)
                return
            }

            // Validate JSON
            _ = try JSONSerialization.jsonObject(with: data, options: .fragmentsAllowed)

            guard let templateURL = Bundle(for: type(of: self)).url(forResource: "preview", withExtension: "html") else {
                handler(nil, PreviewError.templateNotFound)
                return
            }

            var template = try String(contentsOf: templateURL, encoding: .utf8)

            // Base64-encode JSON (safe for embedding - only A-Za-z0-9+/=)
            let jsonBase64 = data.base64EncodedString()
            let fileName = request.fileURL.lastPathComponent
                .replacingOccurrences(of: "\\", with: "\\\\")
                .replacingOccurrences(of: "\"", with: "\\\"")
            let fileSize = formatFileSize(data.count)

            // Inject data as a script tag right before </head>
            let dataScript = """
            <script>
            window.__JSON_BASE64 = "\(jsonBase64)";
            window.__FILE_NAME = "\(fileName)";
            window.__FILE_SIZE = "\(fileSize)";
            </script>
            """

            template = template.replacingOccurrences(of: "</head>", with: dataScript + "\n</head>")

            guard let htmlData = template.data(using: .utf8) else {
                handler(nil, PreviewError.encodingFailed)
                return
            }

            let reply = QLPreviewReply(dataOfContentType: UTType.html, contentSize: CGSize(width: 800, height: 600)) { _ in
                return htmlData
            }

            handler(reply, nil)

        } catch {
            handler(nil, error)
        }
    }

    private func formatFileSize(_ bytes: Int) -> String {
        let formatter = ByteCountFormatter()
        formatter.countStyle = .file
        return formatter.string(fromByteCount: Int64(bytes))
    }
}

enum PreviewError: Error, LocalizedError {
    case fileTooLarge
    case templateNotFound
    case encodingFailed

    var errorDescription: String? {
        switch self {
        case .fileTooLarge: return "File exceeds 10 MB limit"
        case .templateNotFound: return "Preview template not found"
        case .encodingFailed: return "Failed to encode HTML as UTF-8"
        }
    }
}
