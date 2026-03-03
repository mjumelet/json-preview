import SwiftUI

struct ContentView: View {
    var body: some View {
        VStack(spacing: 24) {
            Image(systemName: "doc.text.magnifyingglass")
                .font(.system(size: 64))
                .foregroundStyle(.secondary)

            Text("JSON Preview")
                .font(.largeTitle)
                .fontWeight(.bold)

            Text("Quick Look Extension Installed")
                .font(.title3)
                .foregroundStyle(.secondary)

            VStack(alignment: .leading, spacing: 12) {
                instructionRow(number: "1", text: "Select a .json file in Finder")
                instructionRow(number: "2", text: "Press Space to preview")
                instructionRow(number: "3", text: "Use search, expand/collapse, and copy features")
            }
            .padding()
            .background(.quaternary.opacity(0.5))
            .clipShape(RoundedRectangle(cornerRadius: 12))

            Text("If the extension doesn't appear, enable it in\nSystem Settings > Extensions > Quick Look")
                .font(.caption)
                .foregroundStyle(.tertiary)
                .multilineTextAlignment(.center)
        }
        .padding(40)
    }

    private func instructionRow(number: String, text: String) -> some View {
        HStack(spacing: 12) {
            Text(number)
                .font(.caption)
                .fontWeight(.bold)
                .frame(width: 24, height: 24)
                .background(.blue)
                .foregroundStyle(.white)
                .clipShape(Circle())
            Text(text)
                .font(.body)
        }
    }
}

#Preview {
    ContentView()
}
