# JSON Preview - Development Notes

## Architecture

Two-target macOS app built with XcodeGen (`project.yml`):

- **JSONPreview** - Container app (SwiftUI). Running it once registers the Quick Look extension.
- **PreviewExtension** - Quick Look Preview Extension (`.appex`). Uses the **data-based** `QLPreviewProvider` approach, returning HTML via `QLPreviewReply`.

## Key Learnings

### Quick Look Extension Approaches

There are two ways to build a Quick Look preview extension:

1. **View-controller based** (`QLPreviewingController` on `NSViewController`) — you provide a view. Set `QLIsDataBasedPreview = false`.
2. **Data-based** (`QLPreviewProvider` subclass conforming to `QLPreviewingController`) — you return data via `QLPreviewReply`. Set `QLIsDataBasedPreview = true`.

**This project uses the data-based approach.** The view-controller approach with WKWebView does not work reliably because `WKNavigationDelegate.didFinish` never fires in the Quick Look extension context, meaning you can't wait for async HTML rendering before signalling readiness.

### WKWebView Does NOT Work in QL Extensions

- `loadHTMLString` is async but `preparePreviewOfFile` needs to call `handler(nil)` when content is ready
- `WKNavigationDelegate.didFinish` never fires in the QL extension sandbox
- `evaluateJavaScript` callbacks also never fire
- Calling `handler(nil)` immediately produces "did not produce any preview" because the view is empty

### Data-Based HTML Preview (What Works)

Return HTML data via `QLPreviewReply(dataOfContentType: UTType.html, ...)`. Quick Look renders the HTML in its own web view — no WKWebView management needed. JavaScript, CSS, and full interactivity all work.

### Code Signing

Quick Look extensions **require** Apple Developer certificate signing. Ad-hoc signing (`-`) is not sufficient — the extension won't be loaded by the system. Use `DEVELOPMENT_TEAM=<team-id>` with `CODE_SIGN_STYLE=Automatic`.

### Extension Registration Pitfalls

- Multiple copies can register simultaneously (Xcode DerivedData, build dir, /Applications). The system may load any one of them. Clean up DerivedData builds to avoid confusion.
- `cp -R` on macOS **merges** directories — it doesn't replace them. Always `rm -rf` the destination app bundle before copying.
- After installing, kill `quicklookd` and `PreviewExtension` processes, then `qlmanage -r cache && qlmanage -r` to force reload.

### Info.plist

- `QLIsDataBasedPreview`, `QLSupportedContentTypes` must be inside `NSExtension > NSExtensionAttributes`. Do NOT duplicate them at the top level.
- `NSExtensionPrincipalClass` must be `$(PRODUCT_MODULE_NAME).PreviewProvider`.
- XcodeGen overwrites Info.plist by default. Use `INFOPLIST_FILE` + `GENERATE_INFOPLIST_FILE: false` in project.yml to prevent this.

### XcodeGen

- Cannot handle nested dictionaries in `info.properties` (e.g., `NSExtensionAttributes`). Use a separate hand-crafted Info.plist instead.
- XcodeGen does not generate schemes when using `-target` builds. Use `SYMROOT` instead of `-derivedDataPath` (which requires `-scheme`).

## Build & Install

```bash
make install DEVELOPMENT_TEAM=<your-team-id>
```

## Data Flow

1. Swift reads JSON file, validates it, base64-encodes it
2. Injects base64 data + metadata into HTML template via `<script>` tag before `</head>`
3. Returns HTML as `QLPreviewReply` with `UTType.html`
4. Quick Look renders HTML with full JS/CSS interactivity
5. JavaScript decodes base64 → UTF-8 → `JSON.parse` → builds interactive DOM tree
