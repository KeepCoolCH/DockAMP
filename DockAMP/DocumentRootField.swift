import SwiftUI
import AppKit

struct DocumentRootField: View {
    @Binding var path: String

    var body: some View {
        HStack {
            TextField("Path", text: $path)
                .textFieldStyle(.roundedBorder)

            Button {
                let panel = NSOpenPanel()
                panel.canChooseFiles = false
                panel.canChooseDirectories = true
                panel.allowsMultipleSelection = false
                panel.canCreateDirectories = true
                panel.message = "Select the document root directory"

                if panel.runModal() == .OK, let url = panel.url {
                    path = url.path
                }
            } label: {
                Label("Choose...", systemImage: "folder")
            }
        }
    }
}
