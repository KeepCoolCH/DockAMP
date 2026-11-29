import SwiftUI

struct AppRuntimeConfigView: View {
    @ObservedObject var viewModel: ServerViewModel
    @StateObject private var pythonVersionStore = AppRuntimeVersionStore.python
    @StateObject private var nodeVersionStore = AppRuntimeVersionStore.node

    var body: some View {
        Form {
            Section(viewModel.configuration.serverType.rawValue) {
                if viewModel.configuration.serverType == .python {
                    Picker("Version", selection: $viewModel.configuration.pythonSettings.version) {
                        ForEach(pythonVersionStore.versions(including: viewModel.configuration.pythonSettings.version), id: \.self) {
                            Text("Python \($0)").tag($0)
                        }
                    }
                    Picker("Framework", selection: $viewModel.configuration.pythonSettings.framework) {
                        ForEach(PythonFramework.allCases) { framework in
                            Text(framework.displayName).tag(framework)
                        }
                    }
                    .onChange(of: viewModel.configuration.pythonSettings.framework) { oldValue, newValue in
                        applyPythonFrameworkDefaults(from: oldValue, to: newValue)
                    }
                    numericField("Internal Port", value: $viewModel.configuration.pythonSettings.containerPort)
                    textField("Start Command", text: $viewModel.configuration.pythonSettings.startCommand)
                    LabeledContent("Requirements") {
                        TextEditor(text: $viewModel.configuration.pythonSettings.requirements)
                            .font(.system(.body, design: .monospaced))
                            .frame(minHeight: 100)
                    }
                } else {
                    Picker("Version", selection: $viewModel.configuration.nodeSettings.version) {
                        ForEach(nodeVersionStore.versions(including: viewModel.configuration.nodeSettings.version), id: \.self) {
                            Text("Node.js \($0)").tag($0)
                        }
                    }
                    Picker("Framework", selection: $viewModel.configuration.nodeSettings.framework) {
                        ForEach(NodeFramework.allCases) { framework in
                            Text(framework.displayName).tag(framework)
                        }
                    }
                    .onChange(of: viewModel.configuration.nodeSettings.framework) { oldValue, newValue in
                        applyNodeFrameworkDefaults(from: oldValue, to: newValue)
                    }
                    numericField("Internal Port", value: $viewModel.configuration.nodeSettings.containerPort)
                    textField("Start Command", text: $viewModel.configuration.nodeSettings.startCommand)
                    textField("Install Command", text: $viewModel.configuration.nodeSettings.installCommand)
                }
            }

            Section("Document Root") {
                DocumentRootField(path: $viewModel.configuration.webServerDocumentRoot)
            }

            Section("Runtime & Tools") {
                if viewModel.configuration.serverType == .python {
                    Toggle("Use virtual environment", isOn: $viewModel.configuration.pythonSettings.tools.useVenv)
                    Toggle("Upgrade pip on startup", isOn: $viewModel.configuration.pythonSettings.tools.upgradePip)
                    Toggle("Auto Reload", isOn: $viewModel.configuration.pythonSettings.tools.autoReload)
                    Toggle("Install Git", isOn: $viewModel.configuration.pythonSettings.tools.git)
                    Toggle("Install curl and wget", isOn: $viewModel.configuration.pythonSettings.tools.curlWget)
                    Toggle("Install build tools", isOn: $viewModel.configuration.pythonSettings.tools.buildTools)
                    Toggle("Install MySQL/MariaDB client libraries", isOn: $viewModel.configuration.pythonSettings.tools.mysql)
                    Toggle("Install PostgreSQL client libraries", isOn: $viewModel.configuration.pythonSettings.tools.postgres)
                } else {
                    Picker("Package Manager", selection: $viewModel.configuration.nodeSettings.packageManager) {
                        ForEach(NodePackageManager.allCases, id: \.self) { manager in
                            Text(manager.rawValue).tag(manager)
                        }
                    }
                    .onChange(of: viewModel.configuration.nodeSettings.packageManager) { old, new in
                        let framework = viewModel.configuration.nodeSettings.framework
                        if viewModel.configuration.nodeSettings.installCommand == old.installCommand(for: framework) {
                            viewModel.configuration.nodeSettings.installCommand = new.installCommand(for: framework)
                        }
                        if viewModel.configuration.nodeSettings.startCommand == old.startCommand(for: framework) {
                            viewModel.configuration.nodeSettings.startCommand = new.startCommand(for: framework)
                        }
                    }
                    Toggle("Use node_modules volume", isOn: $viewModel.configuration.nodeSettings.useNodeModulesVolume)
                    Toggle("Auto Reload", isOn: $viewModel.configuration.nodeSettings.autoReload)
                }
            }

            NPMProxyHostSettingsSection(viewModel: viewModel)

            Section("Container") {
                textField("CPU Cores (--cpus)", text: $viewModel.configuration.webServerCPUs)
                textField("RAM Limit (--memory)", text: $viewModel.configuration.webServerMemoryLimit)
                textField("Additional docker run arguments", text: $viewModel.configuration.webServerAdditionalRunArgs)
            }

            Section {
                Button("Save Changes") {
                    NSApp.keyWindow?.endEditing(for: nil)
                    NSApp.mainWindow?.endEditing(for: nil)
                    Task { await viewModel.saveConfigurationAndRestartIfRunning() }
                }
                .buttonStyle(.borderedProminent)
                .disabled(!viewModel.canSaveAndRestart)
            }
        }
        .formStyle(.grouped)
        .padding()
        .task(id: viewModel.configuration.serverType) {
            let store = viewModel.configuration.serverType == .python ? pythonVersionStore : nodeVersionStore
            await store.refreshIfNeeded()
        }
    }

    private func textField(_ label: String, text: Binding<String>) -> some View {
        LabeledContent(label) {
            TextField("", text: text).textFieldStyle(.roundedBorder).frame(minWidth: 260)
        }
    }

    private func numericField(_ label: String, value: Binding<Int>) -> some View {
        LabeledContent(label) {
            TextField("", value: value, format: .number.grouping(.never))
                .textFieldStyle(.roundedBorder).frame(width: 110)
        }
    }

    private func applyPythonFrameworkDefaults(from oldValue: PythonFramework, to newValue: PythonFramework) {
        let knownCommands = Set(PythonFramework.allCases.map(\.startCommand))
        let knownRequirements = Set(PythonFramework.allCases.map(\.suggestedRequirements) + ["fastapi\nuvicorn"])
        let currentCommand = viewModel.configuration.pythonSettings.startCommand
        let currentRequirements = viewModel.configuration.pythonSettings.requirements
        if currentCommand.isEmpty || knownCommands.contains(currentCommand) || currentCommand == oldValue.startCommand {
            viewModel.configuration.pythonSettings.startCommand = newValue.startCommand
        }
        if currentRequirements.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
            || knownRequirements.contains(currentRequirements)
            || currentRequirements == oldValue.suggestedRequirements {
            viewModel.configuration.pythonSettings.requirements = newValue.suggestedRequirements
        }
        viewModel.configuration.pythonSettings.containerPort = newValue.containerPort
    }

    private func applyNodeFrameworkDefaults(from oldValue: NodeFramework, to newValue: NodeFramework) {
        let manager = viewModel.configuration.nodeSettings.packageManager
        let knownCommands = Set(NodeFramework.allCases.map { manager.startCommand(for: $0) })
        let knownInstalls = Set(NodeFramework.allCases.map { manager.installCommand(for: $0) })
        let currentCommand = viewModel.configuration.nodeSettings.startCommand
        let currentInstall = viewModel.configuration.nodeSettings.installCommand
        if currentCommand.isEmpty || knownCommands.contains(currentCommand) {
            viewModel.configuration.nodeSettings.startCommand = manager.startCommand(for: newValue)
        }
        if currentInstall.isEmpty || knownInstalls.contains(currentInstall) {
            viewModel.configuration.nodeSettings.installCommand = manager.installCommand(for: newValue)
        }
        viewModel.configuration.nodeSettings.containerPort = newValue.containerPort
    }
}
