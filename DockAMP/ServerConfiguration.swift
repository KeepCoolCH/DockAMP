import Foundation

enum ServerType: String, CaseIterable, Codable {
    case php = "Web/PHP"
    case python = "Python"
    case node = "Node.js"

    var isAppServer: Bool { self != .php }
}

enum WebServerType: String, CaseIterable, Codable {
    case apache = "Apache"
    case nginx = "Nginx"
    
    var dockerImage: String {
        switch self {
        case .apache:
            return "httpd"
        case .nginx:
            return "nginx"
        }
    }
    
    var defaultTag: String {
        return "latest"
    }
}

enum DatabaseType: String, CaseIterable, Codable {
    case mysql = "MySQL"
    case mariadb = "MariaDB"
    case postgres = "PostgreSQL"
    
    var dockerImage: String {
        switch self {
        case .mysql:
            return "mysql"
        case .mariadb:
            return "mariadb"
        case .postgres:
            return "postgres"
        }
    }
    
    var defaultTag: String {
        return "latest"
    }
    
    var defaultPort: Int {
        switch self {
        case .mysql, .mariadb:
            return 3306
        case .postgres:
            return 5432
        }
    }
}

enum DatabaseAttachmentMode: String, CaseIterable, Codable {
    case none = "No Database"
    case global = "Global Database"
    case dedicated = "Dedicated Container"

    init(from decoder: Decoder) throws {
        let container = try decoder.singleValueContainer()
        let raw = try container.decode(String.self)

        switch raw {
        case DatabaseAttachmentMode.none.rawValue, "Keine Datenbank":
            self = .none
        case DatabaseAttachmentMode.global.rawValue, "Globale Datenbank":
            self = .global
        case DatabaseAttachmentMode.dedicated.rawValue, "Separater Container":
            self = .dedicated
        default:
            self = .global
        }
    }

    func encode(to encoder: Encoder) throws {
        var container = encoder.singleValueContainer()
        try container.encode(rawValue)
    }

    var displayName: String {
        switch self {
        case .none:
            return rawValue
        case .global:
            return rawValue
        case .dedicated:
            return rawValue
        }
    }
}

enum ApacheMPMType: String, CaseIterable, Codable {
    case event
    case worker
    case prefork
}

struct ServerConfiguration: Codable, Identifiable {
    var id = UUID()
    var name: String
    var createdAt: Date
    var updatedAt: Date
    var autoStartOnAppLaunch: Bool
    var serverType: ServerType
    
    var webServerType: WebServerType
    var webServerPort: Int
    var webServerDocumentRoot: String
    var additionalContainerMounts: String
    var webServerCPUs: String
    var webServerMemoryLimit: String
    var webServerAdditionalRunArgs: String
    var apacheSettings: ApacheSettings
    var nginxSettings: NginxSettings
    
    var phpVersion: String
    var phpCPUs: String
    var phpMemoryLimit: String
    var phpSettings: PHPSettings
    var pythonSettings: PythonServerSettings
    var nodeSettings: NodeServerSettings
    var npmProxyEnabled: Bool
    var npmProxyHostID: Int?
    var npmProxyStatus: String
    var npmProxyError: String
    
    var databaseAttachmentMode: DatabaseAttachmentMode
    var databaseType: DatabaseType
    var databasePort: Int
    var dedicatedDatabaseCPUs: String
    var dedicatedDatabaseMemoryLimit: String
    var databaseSettings: DatabaseSettings

    var webContainerName: String { "\(name.lowercased().replacingOccurrences(of: " ", with: "_"))_web" }
    var phpContainerName: String { "\(name.lowercased().replacingOccurrences(of: " ", with: "_"))_php" }
    var pythonContainerName: String { "\(name.lowercased().replacingOccurrences(of: " ", with: "_"))_python" }
    var nodeContainerName: String { "\(name.lowercased().replacingOccurrences(of: " ", with: "_"))_node" }
    var primaryContainerName: String {
        switch serverType {
        case .php: return webContainerName
        case .python: return pythonContainerName
        case .node: return nodeContainerName
        }
    }
    var dbContainerName: String { "\(name.lowercased().replacingOccurrences(of: " ", with: "_"))_db" }
    var dbDataVolumeName: String { "\(name.lowercased().replacingOccurrences(of: " ", with: "_"))_database_data" }
    var networkName: String { "\(name.lowercased().replacingOccurrences(of: " ", with: "_"))_network" }
    var phpDockerImage: String { "php:\(phpVersion)-fpm" }
    
    init(name: String = "My Server") {
        self.id = UUID()
        self.name = name
        self.createdAt = Date()
        self.updatedAt = Date()
        self.autoStartOnAppLaunch = true
        self.serverType = .php
        
        self.webServerType = .nginx
        self.webServerPort = 8081
        self.webServerDocumentRoot = NSHomeDirectory() + "/Sites"
        self.additionalContainerMounts = ""
        self.webServerCPUs = ""
        self.webServerMemoryLimit = ""
        self.webServerAdditionalRunArgs = ""
        self.apacheSettings = ApacheSettings()
        self.nginxSettings = NginxSettings()
        
        self.phpVersion = PHPVersionCatalog.defaultVersion
        self.phpCPUs = ""
        self.phpMemoryLimit = ""
        self.phpSettings = PHPSettings()
        self.pythonSettings = PythonServerSettings()
        self.nodeSettings = NodeServerSettings()
        self.npmProxyEnabled = false
        self.npmProxyHostID = nil
        self.npmProxyStatus = "disabled"
        self.npmProxyError = ""
        
        self.databaseType = .mysql
        self.databasePort = 3306
        self.dedicatedDatabaseCPUs = ""
        self.dedicatedDatabaseMemoryLimit = ""
        self.databaseSettings = DatabaseSettings()
        self.databaseAttachmentMode = .global
    }

    private enum CodingKeys: String, CodingKey {
        case id
        case name
        case createdAt
        case updatedAt
        case autoStartOnAppLaunch
        case serverType
        case webServerType
        case webServerPort
        case webServerDocumentRoot
        case additionalContainerMounts
        case webServerCPUs
        case webServerMemoryLimit
        case webServerAdditionalRunArgs
        case apacheSettings
        case nginxSettings
        case phpVersion
        case phpCPUs
        case phpMemoryLimit
        case phpSettings
        case pythonSettings
        case nodeSettings
        case npmProxyEnabled
        case npmProxyHostID
        case npmProxyStatus
        case npmProxyError
        case databaseType
        case databasePort
        case dedicatedDatabaseCPUs
        case dedicatedDatabaseMemoryLimit
        case databaseSettings
        case databaseAttachmentMode
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)

        id = try container.decodeIfPresent(UUID.self, forKey: .id) ?? UUID()
        name = try container.decodeIfPresent(String.self, forKey: .name) ?? "My Server"
        createdAt = try container.decodeIfPresent(Date.self, forKey: .createdAt) ?? Date()
        updatedAt = try container.decodeIfPresent(Date.self, forKey: .updatedAt) ?? Date()
        autoStartOnAppLaunch = try container.decodeIfPresent(Bool.self, forKey: .autoStartOnAppLaunch) ?? false
        serverType = try container.decodeIfPresent(ServerType.self, forKey: .serverType) ?? .php
        webServerType = try container.decodeIfPresent(WebServerType.self, forKey: .webServerType) ?? .nginx
        webServerPort = try container.decodeIfPresent(Int.self, forKey: .webServerPort) ?? 8081
        webServerDocumentRoot = try container.decodeIfPresent(String.self, forKey: .webServerDocumentRoot) ?? (NSHomeDirectory() + "/Sites")
        additionalContainerMounts = try container.decodeIfPresent(String.self, forKey: .additionalContainerMounts) ?? ""
        webServerCPUs = try container.decodeIfPresent(String.self, forKey: .webServerCPUs) ?? ""
        webServerMemoryLimit = try container.decodeIfPresent(String.self, forKey: .webServerMemoryLimit) ?? ""
        webServerAdditionalRunArgs = try container.decodeIfPresent(String.self, forKey: .webServerAdditionalRunArgs) ?? ""
        apacheSettings = (try? container.decode(ApacheSettings.self, forKey: .apacheSettings)) ?? ApacheSettings()
        nginxSettings = (try? container.decode(NginxSettings.self, forKey: .nginxSettings)) ?? NginxSettings()
        phpVersion = try container.decodeIfPresent(String.self, forKey: .phpVersion)
            ?? LegacyPHPVersion.php83.rawValue
        phpCPUs = try container.decodeIfPresent(String.self, forKey: .phpCPUs) ?? ""
        phpMemoryLimit = try container.decodeIfPresent(String.self, forKey: .phpMemoryLimit) ?? ""
        phpSettings = try container.decodeIfPresent(PHPSettings.self, forKey: .phpSettings) ?? PHPSettings()
        pythonSettings = try container.decodeIfPresent(PythonServerSettings.self, forKey: .pythonSettings) ?? PythonServerSettings()
        nodeSettings = try container.decodeIfPresent(NodeServerSettings.self, forKey: .nodeSettings) ?? NodeServerSettings()
        npmProxyEnabled = try container.decodeIfPresent(Bool.self, forKey: .npmProxyEnabled) ?? false
        npmProxyHostID = try container.decodeIfPresent(Int.self, forKey: .npmProxyHostID)
        npmProxyStatus = try container.decodeIfPresent(String.self, forKey: .npmProxyStatus) ?? (npmProxyEnabled ? "not_created" : "disabled")
        npmProxyError = try container.decodeIfPresent(String.self, forKey: .npmProxyError) ?? ""
        databaseType = try container.decodeIfPresent(DatabaseType.self, forKey: .databaseType) ?? .mysql
        databasePort = try container.decodeIfPresent(Int.self, forKey: .databasePort) ?? 3306
        dedicatedDatabaseCPUs = try container.decodeIfPresent(String.self, forKey: .dedicatedDatabaseCPUs) ?? ""
        dedicatedDatabaseMemoryLimit = try container.decodeIfPresent(String.self, forKey: .dedicatedDatabaseMemoryLimit) ?? ""
        databaseSettings = try container.decodeIfPresent(DatabaseSettings.self, forKey: .databaseSettings) ?? DatabaseSettings()
        databaseAttachmentMode = try container.decodeIfPresent(DatabaseAttachmentMode.self, forKey: .databaseAttachmentMode) ?? .global
    }
}

struct PythonRuntimeTools: Codable {
    var useVenv = false
    var upgradePip = false
    var autoReload = false
    var git = false
    var curlWget = false
    var buildTools = false
    var mysql = false
    var postgres = false

    func startup(requirementsPath: String, command: String) -> String {
        var packages: [String] = []
        if git { packages.append("git") }
        if curlWget { packages += ["curl", "wget"] }
        if buildTools { packages.append("build-essential") }
        if mysql { packages.append("default-libmysqlclient-dev") }
        if postgres { packages.append("libpq-dev") }
        var steps = ["set -e"]
        if !packages.isEmpty {
            steps.append("apt-get update && apt-get install -y --no-install-recommends " + packages.joined(separator: " ") + " && rm -rf /var/lib/apt/lists/*")
        }
        if useVenv { steps.append("python -m venv /venv && . /venv/bin/activate") }
        if upgradePip { steps.append("python -m pip install --upgrade pip") }
        steps.append("if [ -f \(requirementsPath) ]; then python -m pip install --disable-pip-version-check -r \(requirementsPath); fi")
        if autoReload {
            steps.append("python -m pip install watchfiles")
            let target = "sh -c " + Self.shellQuote(command)
            steps.append("exec watchfiles --filter python --target-type command \(Self.shellQuote(target)) /app")
        } else {
            steps.append(command)
        }
        return steps.joined(separator: "; ")
    }

    private static func shellQuote(_ value: String) -> String {
        "'" + value.replacingOccurrences(of: "'", with: "'\"'\"'") + "'"
    }
}

enum NodePackageManager: String, Codable, CaseIterable {
    case npm, yarn, pnpm

    func installCommand(for framework: NodeFramework) -> String {
        guard self != .npm else { return framework.installCommand }
        let dependencies = framework.installCommand.dropFirst("npm install".count)
        return dependencies.isEmpty ? "\(rawValue) install" : "\(rawValue) add\(dependencies)"
    }

    func startCommand(for framework: NodeFramework) -> String {
        guard self != .npm else { return framework.startCommand }
        if framework.startCommand == "npm start" { return "\(rawValue) run start" }
        return "\(rawValue) run dev" + framework.startCommand.dropFirst("npm run dev --".count)
    }
}

struct PythonServerSettings: Codable {
    static let defaultVersion = "3.15"
    static let supportedVersions = [defaultVersion, "3.14", "3.13", "3.12", "3.11", "3.10", "3.9"]

    var version = Self.defaultVersion
    var framework: PythonFramework = .generic
    var containerPort = 8000
    var startCommand = "python app.py"
    var requirements = ""

    var tools = PythonRuntimeTools()

    private enum CodingKeys: String, CodingKey { case version, framework, containerPort, startCommand, requirements, tools }
    init() {}
    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        version = try container.decodeIfPresent(String.self, forKey: .version) ?? "3.13"
        framework = try container.decodeIfPresent(PythonFramework.self, forKey: .framework) ?? .generic
        containerPort = try container.decodeIfPresent(Int.self, forKey: .containerPort) ?? 8000
        startCommand = try container.decodeIfPresent(String.self, forKey: .startCommand) ?? "python app.py"
        requirements = try container.decodeIfPresent(String.self, forKey: .requirements) ?? ""
        tools = try container.decodeIfPresent(PythonRuntimeTools.self, forKey: .tools) ?? PythonRuntimeTools()
    }
}

struct NodeServerSettings: Codable {
    var version = "22"
    var framework: NodeFramework = .generic
    var containerPort = 3000
    var startCommand = "npm start"
    var installCommand = "npm install"
    var useNodeModulesVolume = true
    var packageManager: NodePackageManager = .npm
    var autoReload = false

    private enum CodingKeys: String, CodingKey { case version, framework, containerPort, startCommand, installCommand, useNodeModulesVolume, packageManager, autoReload }
    init() {}
    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        version = try container.decodeIfPresent(String.self, forKey: .version) ?? "22"
        framework = try container.decodeIfPresent(NodeFramework.self, forKey: .framework) ?? .generic
        containerPort = try container.decodeIfPresent(Int.self, forKey: .containerPort) ?? 3000
        startCommand = try container.decodeIfPresent(String.self, forKey: .startCommand) ?? "npm start"
        installCommand = try container.decodeIfPresent(String.self, forKey: .installCommand) ?? "npm install"
        useNodeModulesVolume = try container.decodeIfPresent(Bool.self, forKey: .useNodeModulesVolume) ?? true
        packageManager = try container.decodeIfPresent(NodePackageManager.self, forKey: .packageManager) ?? .npm
        autoReload = try container.decodeIfPresent(Bool.self, forKey: .autoReload) ?? false
    }

    var startupCommand: String {
        var steps = ["set -e"]
        if packageManager != .npm {
            let package = packageManager == .pnpm ? "pnpm@10" : "yarn@1"
            steps.append("command -v \(packageManager.rawValue) >/dev/null 2>&1 || npm install --global \(package)")
        }
        let install = installCommand.trimmingCharacters(in: .whitespacesAndNewlines)
        if !install.isEmpty { steps.append(install) }
        if autoReload {
            let quotedCommand = startCommand.replacingOccurrences(of: "'", with: "'\"'\"'")
            steps.append("exec npx --yes nodemon --legacy-watch --ext js,mjs,cjs,ts,tsx,jsx,json --exec '\(quotedCommand)'")
        } else {
            steps.append(startCommand)
        }
        return steps.joined(separator: "\n")
    }
}

enum PythonFramework: String, CaseIterable, Codable, Identifiable {
    case generic, fastapi, flask, django, streamlit, gradio

    var id: String { rawValue }
    var displayName: String { rawValue == "generic" ? "Generic" : rawValue.capitalized }
    var containerPort: Int {
        switch self {
        case .flask: return 5000
        case .streamlit: return 8501
        case .gradio: return 7860
        default: return 8000
        }
    }
    var startCommand: String {
        switch self {
        case .generic: return "python app.py"
        case .fastapi: return "uvicorn main:app --host 0.0.0.0 --port 8000"
        case .flask: return "flask run --host 0.0.0.0 --port 5000"
        case .django: return "python manage.py runserver 0.0.0.0:8000"
        case .streamlit: return "streamlit run app.py --server.address 0.0.0.0 --server.port 8501"
        case .gradio: return "python app.py"
        }
    }
    var suggestedRequirements: String {
        switch self {
        case .generic: return ""
        case .fastapi: return "fastapi\nuvicorn[standard]"
        case .flask: return "flask"
        case .django: return "django"
        case .streamlit: return "streamlit"
        case .gradio: return "gradio"
        }
    }
}

enum NodeFramework: String, CaseIterable, Codable, Identifiable {
    case generic, express, fastify, next, vite, nuxt

    var id: String { rawValue }
    var displayName: String {
        switch self {
        case .generic: return "Generic"
        case .next: return "Next.js"
        case .vite: return "Vite"
        case .nuxt: return "Nuxt"
        default: return rawValue.capitalized
        }
    }
    var containerPort: Int { self == .vite ? 5173 : 3000 }
    var startCommand: String {
        switch self {
        case .generic, .express, .fastify: return "npm start"
        case .next: return "npm run dev -- --hostname 0.0.0.0 --port 3000"
        case .vite: return "npm run dev -- --host 0.0.0.0 --port 5173"
        case .nuxt: return "npm run dev -- --host 0.0.0.0 --port 3000"
        }
    }
    var installCommand: String {
        switch self {
        case .generic: return "npm install"
        case .express: return "npm install express"
        case .fastify: return "npm install fastify"
        case .next: return "npm install next react react-dom"
        case .vite: return "npm install @vitejs/plugin-react vite react react-dom"
        case .nuxt: return "npm install nuxt"
        }
    }
}

private enum LegacyPHPVersion: String, CaseIterable, Codable {
    case php83 = "8.3"
    case php82 = "8.2"
    case php81 = "8.1"
    case php80 = "8.0"
    case php74 = "7.4"
}

struct PHPSettings: Codable {
    var memoryLimit: String = "256M"
    var maxExecutionTime: Int = 300
    var maxInputTime: Int = 300
    var maxInputVars: Int = 1000
    var defaultSocketTimeout: Int = 60
    var realpathCacheSize: String = "4096K"
    var realpathCacheTTL: Int = 120
    var uploadMaxFilesize: String = "64M"
    var postMaxSize: String = "64M"
    var fileUploadsEnabled: Bool = true
    var maxFileUploads: Int = 20
    var displayErrors: Bool = true
    var displayStartupErrors: Bool = true
    var logErrors: Bool = true
    var errorLogPath: String = "/proc/self/fd/2"
    var errorReporting: String = "E_ALL"
    var timezone: String = "Europe/Zurich"
    var exposePHP: Bool = false
    var allowURLFopen: Bool = true
    var allowURLInclude: Bool = false
    var disableFunctions: String = ""
    var sessionSaveHandler: String = "files"
    var sessionSavePath: String = "/tmp"
    var sessionGCMaxLifetime: Int = 1440
    var sessionCookieSecure: Bool = false
    var sessionCookieHTTPOnly: Bool = true
    var sessionCookieSameSite: String = "Lax"
    var opcacheEnabled: Bool = true
    var opcacheMemoryConsumption: Int = 128
    var opcacheMaxAcceleratedFiles: Int = 10000
    var opcacheValidateTimestamps: Bool = true
    var opcacheRevalidateFreq: Int = 2
    var opcacheJITEnabled: Bool = false
    var opcacheJITBufferSize: String = "128M"
    var opcacheJITMode: String = "1255"
    var enableMySQLExtensions: Bool = true
    var enableGD: Bool = false
    var enableGDWebP: Bool = false
    var enableGDAvif: Bool = false
    var enableIntl: Bool = false
    var enableZip: Bool = false
    var enableBCMath: Bool = false
    var enableExif: Bool = false
    var enableSOAP: Bool = false
    var enableXSL: Bool = false
    var enablePDOPgSQL: Bool = false
    var enablePgSQL: Bool = false
    var enableMBString: Bool = false
    var enableSockets: Bool = false
    var enablePCNTL: Bool = false
    var enablePDOSQLite: Bool = false
    var enableSQLite3: Bool = false
    var enableCurlExtension: Bool = false
    var enableDOMExtension: Bool = false
    var enableXMLExtension: Bool = false
    var enableSimpleXMLExtension: Bool = false
    var enableFTPExtension: Bool = false
    var enableGettext = false
    var enableRedisExtension: Bool = false
    var enableImagickExtension: Bool = false
    var enableXdebugExtension: Bool = false
    var enableSSH2Extension: Bool = false
    var enableMemcached = false
    var installZipBinaryTools: Bool = false
    var installLibarchiveTools: Bool = false
    var installICUFullData: Bool = false
    var installGitTool: Bool = false
    var installCurlWgetTools: Bool = false
    var installEditorsNanoVim: Bool = false
    var installTreeTool: Bool = false
    var installRsyncTool: Bool = false
    var installFFmpegTool: Bool = false
    var installGhostscriptTool: Bool = false
    var installImageMagickTools: Bool = false
    var installNodeJSTools: Bool = false
    var installComposerTool: Bool = false
    var fpmProcessManager: String = "dynamic"
    var fpmMaxChildren: Int = 20
    var fpmStartServers: Int = 4
    var fpmMinSpareServers: Int = 2
    var fpmMaxSpareServers: Int = 6
    var fpmMaxRequests: Int = 500
    var additionalIniDirectives: String = ""

    init() {}

    private enum CodingKeys: String, CodingKey {
        case memoryLimit, maxExecutionTime, maxInputTime, maxInputVars, defaultSocketTimeout, realpathCacheSize, realpathCacheTTL
        case uploadMaxFilesize, postMaxSize, fileUploadsEnabled, maxFileUploads
        case displayErrors, displayStartupErrors, logErrors, errorLogPath, errorReporting, timezone
        case exposePHP, allowURLFopen, allowURLInclude, disableFunctions
        case sessionSaveHandler, sessionSavePath, sessionGCMaxLifetime, sessionCookieSecure, sessionCookieHTTPOnly, sessionCookieSameSite
        case opcacheEnabled, opcacheMemoryConsumption, opcacheMaxAcceleratedFiles, opcacheValidateTimestamps, opcacheRevalidateFreq, opcacheJITEnabled, opcacheJITBufferSize, opcacheJITMode
        case enableMySQLExtensions, enableGD, enableGDWebP, enableGDAvif, enableIntl, enableZip, enableBCMath, enableExif, enableSOAP, enableXSL, enablePDOPgSQL, enablePgSQL, enableMBString, enableSockets, enablePCNTL, enablePDOSQLite, enableSQLite3, enableCurlExtension, enableDOMExtension, enableXMLExtension, enableSimpleXMLExtension, enableFTPExtension, enableRedisExtension, enableImagickExtension, enableXdebugExtension, enableSSH2Extension
        case installZipBinaryTools, installLibarchiveTools, installICUFullData, installGitTool, installCurlWgetTools, installEditorsNanoVim, installTreeTool, installRsyncTool, installFFmpegTool, installGhostscriptTool, installImageMagickTools, installNodeJSTools, installComposerTool
        case fpmProcessManager, fpmMaxChildren, fpmStartServers, fpmMinSpareServers, fpmMaxSpareServers, fpmMaxRequests
        case additionalIniDirectives
        case enableGettext
        case enableMemcached
    }

    init(from decoder: Decoder) throws {
        self.init()
        let container = try decoder.container(keyedBy: CodingKeys.self)
        memoryLimit = try container.decodeIfPresent(String.self, forKey: .memoryLimit) ?? memoryLimit
        maxExecutionTime = try container.decodeIfPresent(Int.self, forKey: .maxExecutionTime) ?? maxExecutionTime
        maxInputTime = try container.decodeIfPresent(Int.self, forKey: .maxInputTime) ?? maxInputTime
        maxInputVars = try container.decodeIfPresent(Int.self, forKey: .maxInputVars) ?? maxInputVars
        defaultSocketTimeout = try container.decodeIfPresent(Int.self, forKey: .defaultSocketTimeout) ?? defaultSocketTimeout
        realpathCacheSize = try container.decodeIfPresent(String.self, forKey: .realpathCacheSize) ?? realpathCacheSize
        realpathCacheTTL = try container.decodeIfPresent(Int.self, forKey: .realpathCacheTTL) ?? realpathCacheTTL
        uploadMaxFilesize = try container.decodeIfPresent(String.self, forKey: .uploadMaxFilesize) ?? uploadMaxFilesize
        postMaxSize = try container.decodeIfPresent(String.self, forKey: .postMaxSize) ?? postMaxSize
        fileUploadsEnabled = try container.decodeIfPresent(Bool.self, forKey: .fileUploadsEnabled) ?? fileUploadsEnabled
        maxFileUploads = try container.decodeIfPresent(Int.self, forKey: .maxFileUploads) ?? maxFileUploads
        displayErrors = try container.decodeIfPresent(Bool.self, forKey: .displayErrors) ?? displayErrors
        displayStartupErrors = try container.decodeIfPresent(Bool.self, forKey: .displayStartupErrors) ?? displayStartupErrors
        logErrors = try container.decodeIfPresent(Bool.self, forKey: .logErrors) ?? logErrors
        errorLogPath = try container.decodeIfPresent(String.self, forKey: .errorLogPath) ?? errorLogPath
        errorReporting = try container.decodeIfPresent(String.self, forKey: .errorReporting) ?? errorReporting
        timezone = try container.decodeIfPresent(String.self, forKey: .timezone) ?? timezone
        exposePHP = try container.decodeIfPresent(Bool.self, forKey: .exposePHP) ?? exposePHP
        allowURLFopen = try container.decodeIfPresent(Bool.self, forKey: .allowURLFopen) ?? allowURLFopen
        allowURLInclude = try container.decodeIfPresent(Bool.self, forKey: .allowURLInclude) ?? allowURLInclude
        disableFunctions = try container.decodeIfPresent(String.self, forKey: .disableFunctions) ?? disableFunctions
        sessionSaveHandler = try container.decodeIfPresent(String.self, forKey: .sessionSaveHandler) ?? sessionSaveHandler
        sessionSavePath = try container.decodeIfPresent(String.self, forKey: .sessionSavePath) ?? sessionSavePath
        sessionGCMaxLifetime = try container.decodeIfPresent(Int.self, forKey: .sessionGCMaxLifetime) ?? sessionGCMaxLifetime
        sessionCookieSecure = try container.decodeIfPresent(Bool.self, forKey: .sessionCookieSecure) ?? sessionCookieSecure
        sessionCookieHTTPOnly = try container.decodeIfPresent(Bool.self, forKey: .sessionCookieHTTPOnly) ?? sessionCookieHTTPOnly
        sessionCookieSameSite = try container.decodeIfPresent(String.self, forKey: .sessionCookieSameSite) ?? sessionCookieSameSite
        opcacheEnabled = try container.decodeIfPresent(Bool.self, forKey: .opcacheEnabled) ?? opcacheEnabled
        opcacheMemoryConsumption = try container.decodeIfPresent(Int.self, forKey: .opcacheMemoryConsumption) ?? opcacheMemoryConsumption
        opcacheMaxAcceleratedFiles = try container.decodeIfPresent(Int.self, forKey: .opcacheMaxAcceleratedFiles) ?? opcacheMaxAcceleratedFiles
        opcacheValidateTimestamps = try container.decodeIfPresent(Bool.self, forKey: .opcacheValidateTimestamps) ?? opcacheValidateTimestamps
        opcacheRevalidateFreq = try container.decodeIfPresent(Int.self, forKey: .opcacheRevalidateFreq) ?? opcacheRevalidateFreq
        opcacheJITEnabled = try container.decodeIfPresent(Bool.self, forKey: .opcacheJITEnabled) ?? opcacheJITEnabled
        opcacheJITBufferSize = try container.decodeIfPresent(String.self, forKey: .opcacheJITBufferSize) ?? opcacheJITBufferSize
        opcacheJITMode = try container.decodeIfPresent(String.self, forKey: .opcacheJITMode) ?? opcacheJITMode
        enableMySQLExtensions = try container.decodeIfPresent(Bool.self, forKey: .enableMySQLExtensions) ?? enableMySQLExtensions
        enableGD = try container.decodeIfPresent(Bool.self, forKey: .enableGD) ?? enableGD
        enableGDWebP = try container.decodeIfPresent(Bool.self, forKey: .enableGDWebP) ?? enableGDWebP
        enableGDAvif = try container.decodeIfPresent(Bool.self, forKey: .enableGDAvif) ?? enableGDAvif
        enableIntl = try container.decodeIfPresent(Bool.self, forKey: .enableIntl) ?? enableIntl
        enableZip = try container.decodeIfPresent(Bool.self, forKey: .enableZip) ?? enableZip
        enableBCMath = try container.decodeIfPresent(Bool.self, forKey: .enableBCMath) ?? enableBCMath
        enableExif = try container.decodeIfPresent(Bool.self, forKey: .enableExif) ?? enableExif
        enableSOAP = try container.decodeIfPresent(Bool.self, forKey: .enableSOAP) ?? enableSOAP
        enableXSL = try container.decodeIfPresent(Bool.self, forKey: .enableXSL) ?? enableXSL
        enablePDOPgSQL = try container.decodeIfPresent(Bool.self, forKey: .enablePDOPgSQL) ?? enablePDOPgSQL
        enablePgSQL = try container.decodeIfPresent(Bool.self, forKey: .enablePgSQL) ?? enablePgSQL
        enableMBString = try container.decodeIfPresent(Bool.self, forKey: .enableMBString) ?? enableMBString
        enableSockets = try container.decodeIfPresent(Bool.self, forKey: .enableSockets) ?? enableSockets
        enablePCNTL = try container.decodeIfPresent(Bool.self, forKey: .enablePCNTL) ?? enablePCNTL
        enablePDOSQLite = try container.decodeIfPresent(Bool.self, forKey: .enablePDOSQLite) ?? enablePDOSQLite
        enableSQLite3 = try container.decodeIfPresent(Bool.self, forKey: .enableSQLite3) ?? enableSQLite3
        enableCurlExtension = try container.decodeIfPresent(Bool.self, forKey: .enableCurlExtension) ?? enableCurlExtension
        enableDOMExtension = try container.decodeIfPresent(Bool.self, forKey: .enableDOMExtension) ?? enableDOMExtension
        enableXMLExtension = try container.decodeIfPresent(Bool.self, forKey: .enableXMLExtension) ?? enableXMLExtension
        enableSimpleXMLExtension = try container.decodeIfPresent(Bool.self, forKey: .enableSimpleXMLExtension) ?? enableSimpleXMLExtension
        enableFTPExtension = try container.decodeIfPresent(Bool.self, forKey: .enableFTPExtension) ?? enableFTPExtension
        enableGettext = try container.decodeIfPresent(Bool.self, forKey: .enableGettext) ?? false
        enableRedisExtension = try container.decodeIfPresent(Bool.self, forKey: .enableRedisExtension) ?? enableRedisExtension
        enableImagickExtension = try container.decodeIfPresent(Bool.self, forKey: .enableImagickExtension) ?? enableImagickExtension
        enableXdebugExtension = try container.decodeIfPresent(Bool.self, forKey: .enableXdebugExtension) ?? enableXdebugExtension
        enableSSH2Extension = try container.decodeIfPresent(Bool.self, forKey: .enableSSH2Extension) ?? enableSSH2Extension
        enableMemcached = try container.decodeIfPresent(Bool.self, forKey: .enableMemcached) ?? false
        installZipBinaryTools = try container.decodeIfPresent(Bool.self, forKey: .installZipBinaryTools) ?? installZipBinaryTools
        installLibarchiveTools = try container.decodeIfPresent(Bool.self, forKey: .installLibarchiveTools) ?? installLibarchiveTools
        installICUFullData = try container.decodeIfPresent(Bool.self, forKey: .installICUFullData) ?? installICUFullData
        installGitTool = try container.decodeIfPresent(Bool.self, forKey: .installGitTool) ?? installGitTool
        installCurlWgetTools = try container.decodeIfPresent(Bool.self, forKey: .installCurlWgetTools) ?? installCurlWgetTools
        installEditorsNanoVim = try container.decodeIfPresent(Bool.self, forKey: .installEditorsNanoVim) ?? installEditorsNanoVim
        installTreeTool = try container.decodeIfPresent(Bool.self, forKey: .installTreeTool) ?? installTreeTool
        installRsyncTool = try container.decodeIfPresent(Bool.self, forKey: .installRsyncTool) ?? installRsyncTool
        installFFmpegTool = try container.decodeIfPresent(Bool.self, forKey: .installFFmpegTool) ?? installFFmpegTool
        installGhostscriptTool = try container.decodeIfPresent(Bool.self, forKey: .installGhostscriptTool) ?? installGhostscriptTool
        installImageMagickTools = try container.decodeIfPresent(Bool.self, forKey: .installImageMagickTools) ?? installImageMagickTools
        installNodeJSTools = try container.decodeIfPresent(Bool.self, forKey: .installNodeJSTools) ?? installNodeJSTools
        installComposerTool = try container.decodeIfPresent(Bool.self, forKey: .installComposerTool) ?? installComposerTool
        fpmProcessManager = try container.decodeIfPresent(String.self, forKey: .fpmProcessManager) ?? fpmProcessManager
        fpmMaxChildren = try container.decodeIfPresent(Int.self, forKey: .fpmMaxChildren) ?? fpmMaxChildren
        fpmStartServers = try container.decodeIfPresent(Int.self, forKey: .fpmStartServers) ?? fpmStartServers
        fpmMinSpareServers = try container.decodeIfPresent(Int.self, forKey: .fpmMinSpareServers) ?? fpmMinSpareServers
        fpmMaxSpareServers = try container.decodeIfPresent(Int.self, forKey: .fpmMaxSpareServers) ?? fpmMaxSpareServers
        fpmMaxRequests = try container.decodeIfPresent(Int.self, forKey: .fpmMaxRequests) ?? fpmMaxRequests
        additionalIniDirectives = try container.decodeIfPresent(String.self, forKey: .additionalIniDirectives) ?? additionalIniDirectives
    }
}

struct ApacheSettings: Codable {
    var mpmType: ApacheMPMType = .event
    var startServers: Int = 2
    var serverLimit: Int = 2
    var threadsPerChild: Int = 25
    var minSpareThreads: Int = 10
    var maxSpareThreads: Int = 25
    var maxRequestWorkers: Int = 50
    var timeout: Int = 60
    var proxyTimeout: Int = 60
    var requestReadTimeout: String = "header=20-40,MinRate=500 body=20,MinRate=500"
    var keepAliveEnabled: Bool = true
    var maxKeepAliveRequests: Int = 100
    var keepAliveTimeout: Int = 2
    var traceEnableOff: Bool = true
    var serverSignatureOff: Bool = true
    var enableSendfile: Bool = false
    var enableMMAP: Bool = false
    var serverTokensProd: Bool = true
    var enableDeflate: Bool = true
    var enableRewrite: Bool = true
    var enableExpires: Bool = false
    var expiresDefault: String = "access plus 7 days"
    var fileETagEnabled: Bool = false
    var requireAllGranted: Bool = true
    var restrictToSpecificIPs: Bool = false
    var allowedIPs: String = ""
    var allowOverrideAll: Bool = true
    var optionIndexes: Bool = false
    var optionIncludes: Bool = false
    var optionExecCGI: Bool = false
    var optionSymLinksIfOwnerMatch: Bool = false
    var optionIncludesNoExec: Bool = false
    var optionFollowSymLinks: Bool = true
    var optionMultiViews: Bool = false
    var forceDirectoryListing: Bool = false
    var logLevel: String = "warn"
    var customLogFormat: String = "%h %l %u %t \\\"%r\\\" %>s %b"
    var customLogTarget: String = "/proc/self/fd/1"
    var errorLogTarget: String = "/proc/self/fd/2"
    var limitRequestBody: Int = 0
    var limitRequestFields: Int = 100
    var limitRequestLine: Int = 8190
    var headerXFrameOptionsEnabled: Bool = true
    var headerXFrameOptionsValue: String = "SAMEORIGIN"
    var headerXContentTypeOptionsEnabled: Bool = true
    var headerReferrerPolicyEnabled: Bool = true
    var headerReferrerPolicyValue: String = "strict-origin-when-cross-origin"
    var headerCSPEnabled: Bool = false
    var headerCSPValue: String = "default-src 'self';"
    var proxyPreserveHost: Bool = true
    var sslProxyEngineEnabled: Bool = false
    var proxyPassRules: String = ""
    var virtualHostDirectives: String = ""
    var additionalDirectives: String = ""

    init() {}

    private enum CodingKeys: String, CodingKey {
        case mpmType, startServers, serverLimit, threadsPerChild, minSpareThreads, maxSpareThreads, maxRequestWorkers
        case timeout, proxyTimeout, requestReadTimeout
        case keepAliveEnabled, maxKeepAliveRequests, keepAliveTimeout
        case traceEnableOff, serverSignatureOff, enableSendfile, enableMMAP, serverTokensProd, enableDeflate, enableRewrite
        case enableExpires, expiresDefault, fileETagEnabled
        case requireAllGranted, restrictToSpecificIPs, allowedIPs, allowOverrideAll
        case optionIndexes, optionIncludes, optionExecCGI, optionSymLinksIfOwnerMatch, optionIncludesNoExec, optionFollowSymLinks, optionMultiViews
        case forceDirectoryListing
        case logLevel, customLogFormat, customLogTarget, errorLogTarget
        case limitRequestBody, limitRequestFields, limitRequestLine
        case headerXFrameOptionsEnabled, headerXFrameOptionsValue
        case headerXContentTypeOptionsEnabled
        case headerReferrerPolicyEnabled, headerReferrerPolicyValue
        case headerCSPEnabled, headerCSPValue
        case proxyPreserveHost, sslProxyEngineEnabled, proxyPassRules
        case virtualHostDirectives, additionalDirectives
    }

    init(from decoder: Decoder) throws {
        self.init()
        let container = try decoder.container(keyedBy: CodingKeys.self)
        mpmType = try container.decodeIfPresent(ApacheMPMType.self, forKey: .mpmType) ?? mpmType
        startServers = try container.decodeIfPresent(Int.self, forKey: .startServers) ?? startServers
        serverLimit = try container.decodeIfPresent(Int.self, forKey: .serverLimit) ?? serverLimit
        threadsPerChild = try container.decodeIfPresent(Int.self, forKey: .threadsPerChild) ?? threadsPerChild
        minSpareThreads = try container.decodeIfPresent(Int.self, forKey: .minSpareThreads) ?? minSpareThreads
        maxSpareThreads = try container.decodeIfPresent(Int.self, forKey: .maxSpareThreads) ?? maxSpareThreads
        maxRequestWorkers = try container.decodeIfPresent(Int.self, forKey: .maxRequestWorkers) ?? maxRequestWorkers
        timeout = try container.decodeIfPresent(Int.self, forKey: .timeout) ?? timeout
        proxyTimeout = try container.decodeIfPresent(Int.self, forKey: .proxyTimeout) ?? proxyTimeout
        requestReadTimeout = try container.decodeIfPresent(String.self, forKey: .requestReadTimeout) ?? requestReadTimeout
        keepAliveEnabled = try container.decodeIfPresent(Bool.self, forKey: .keepAliveEnabled) ?? keepAliveEnabled
        maxKeepAliveRequests = try container.decodeIfPresent(Int.self, forKey: .maxKeepAliveRequests) ?? maxKeepAliveRequests
        keepAliveTimeout = try container.decodeIfPresent(Int.self, forKey: .keepAliveTimeout) ?? keepAliveTimeout
        traceEnableOff = try container.decodeIfPresent(Bool.self, forKey: .traceEnableOff) ?? traceEnableOff
        serverSignatureOff = try container.decodeIfPresent(Bool.self, forKey: .serverSignatureOff) ?? serverSignatureOff
        enableSendfile = try container.decodeIfPresent(Bool.self, forKey: .enableSendfile) ?? enableSendfile
        enableMMAP = try container.decodeIfPresent(Bool.self, forKey: .enableMMAP) ?? enableMMAP
        serverTokensProd = try container.decodeIfPresent(Bool.self, forKey: .serverTokensProd) ?? serverTokensProd
        enableDeflate = try container.decodeIfPresent(Bool.self, forKey: .enableDeflate) ?? enableDeflate
        enableRewrite = try container.decodeIfPresent(Bool.self, forKey: .enableRewrite) ?? enableRewrite
        enableExpires = try container.decodeIfPresent(Bool.self, forKey: .enableExpires) ?? enableExpires
        expiresDefault = try container.decodeIfPresent(String.self, forKey: .expiresDefault) ?? expiresDefault
        fileETagEnabled = try container.decodeIfPresent(Bool.self, forKey: .fileETagEnabled) ?? fileETagEnabled
        requireAllGranted = try container.decodeIfPresent(Bool.self, forKey: .requireAllGranted) ?? requireAllGranted
        restrictToSpecificIPs = try container.decodeIfPresent(Bool.self, forKey: .restrictToSpecificIPs) ?? restrictToSpecificIPs
        allowedIPs = try container.decodeIfPresent(String.self, forKey: .allowedIPs) ?? allowedIPs
        allowOverrideAll = try container.decodeIfPresent(Bool.self, forKey: .allowOverrideAll) ?? allowOverrideAll
        optionIndexes = try container.decodeIfPresent(Bool.self, forKey: .optionIndexes) ?? optionIndexes
        optionIncludes = try container.decodeIfPresent(Bool.self, forKey: .optionIncludes) ?? optionIncludes
        optionExecCGI = try container.decodeIfPresent(Bool.self, forKey: .optionExecCGI) ?? optionExecCGI
        optionSymLinksIfOwnerMatch = try container.decodeIfPresent(Bool.self, forKey: .optionSymLinksIfOwnerMatch) ?? optionSymLinksIfOwnerMatch
        optionIncludesNoExec = try container.decodeIfPresent(Bool.self, forKey: .optionIncludesNoExec) ?? optionIncludesNoExec
        optionFollowSymLinks = try container.decodeIfPresent(Bool.self, forKey: .optionFollowSymLinks) ?? optionFollowSymLinks
        optionMultiViews = try container.decodeIfPresent(Bool.self, forKey: .optionMultiViews) ?? optionMultiViews
        forceDirectoryListing = try container.decodeIfPresent(Bool.self, forKey: .forceDirectoryListing) ?? forceDirectoryListing
        logLevel = try container.decodeIfPresent(String.self, forKey: .logLevel) ?? logLevel
        customLogFormat = try container.decodeIfPresent(String.self, forKey: .customLogFormat) ?? customLogFormat
        customLogTarget = try container.decodeIfPresent(String.self, forKey: .customLogTarget) ?? customLogTarget
        errorLogTarget = try container.decodeIfPresent(String.self, forKey: .errorLogTarget) ?? errorLogTarget
        limitRequestBody = try container.decodeIfPresent(Int.self, forKey: .limitRequestBody) ?? limitRequestBody
        limitRequestFields = try container.decodeIfPresent(Int.self, forKey: .limitRequestFields) ?? limitRequestFields
        limitRequestLine = try container.decodeIfPresent(Int.self, forKey: .limitRequestLine) ?? limitRequestLine
        headerXFrameOptionsEnabled = try container.decodeIfPresent(Bool.self, forKey: .headerXFrameOptionsEnabled) ?? headerXFrameOptionsEnabled
        headerXFrameOptionsValue = try container.decodeIfPresent(String.self, forKey: .headerXFrameOptionsValue) ?? headerXFrameOptionsValue
        headerXContentTypeOptionsEnabled = try container.decodeIfPresent(Bool.self, forKey: .headerXContentTypeOptionsEnabled) ?? headerXContentTypeOptionsEnabled
        headerReferrerPolicyEnabled = try container.decodeIfPresent(Bool.self, forKey: .headerReferrerPolicyEnabled) ?? headerReferrerPolicyEnabled
        headerReferrerPolicyValue = try container.decodeIfPresent(String.self, forKey: .headerReferrerPolicyValue) ?? headerReferrerPolicyValue
        headerCSPEnabled = try container.decodeIfPresent(Bool.self, forKey: .headerCSPEnabled) ?? headerCSPEnabled
        headerCSPValue = try container.decodeIfPresent(String.self, forKey: .headerCSPValue) ?? headerCSPValue
        proxyPreserveHost = try container.decodeIfPresent(Bool.self, forKey: .proxyPreserveHost) ?? proxyPreserveHost
        sslProxyEngineEnabled = try container.decodeIfPresent(Bool.self, forKey: .sslProxyEngineEnabled) ?? sslProxyEngineEnabled
        proxyPassRules = try container.decodeIfPresent(String.self, forKey: .proxyPassRules) ?? proxyPassRules
        virtualHostDirectives = try container.decodeIfPresent(String.self, forKey: .virtualHostDirectives) ?? virtualHostDirectives
        additionalDirectives = try container.decodeIfPresent(String.self, forKey: .additionalDirectives) ?? additionalDirectives
    }
}

struct NginxSettings: Codable {
    var workerProcesses: String = "auto"
    var workerConnections: Int = 1024
    var keepaliveTimeout: Int = 65
    var sendfileEnabled: Bool = true
    var tcpNopushEnabled: Bool = true
    var tcpNodelayEnabled: Bool = true
    var clientBodyTimeout: Int = 60
    var clientHeaderTimeout: Int = 60
    var sendTimeout: Int = 60
    var clientMaxBodySize: String = "64m"
    var gzipEnabled: Bool = true
    var gzipMinLength: Int = 1024
    var tryFilesRule: String = "$uri $uri/ /index.php?$query_string"
    var fastcgiConnectTimeout: Int = 60
    var fastcgiSendTimeout: Int = 60
    var fastcgiReadTimeout: Int = 300
    var fastcgiBufferSize: String = "32k"
    var fastcgiBuffersCount: Int = 8
    var fastcgiBuffersSize: String = "16k"
    var proxyConnectTimeout: Int = 60
    var proxySendTimeout: Int = 60
    var proxyReadTimeout: Int = 60
    var autoIndexEnabled: Bool = false
    var accessLogEnabled: Bool = true
    var errorLogLevel: String = "warn"
    var headerXFrameOptionsEnabled: Bool = true
    var headerXFrameOptionsValue: String = "SAMEORIGIN"
    var headerXContentTypeOptionsEnabled: Bool = true
    var headerReferrerPolicyEnabled: Bool = true
    var headerReferrerPolicyValue: String = "strict-origin-when-cross-origin"
    var headerCSPEnabled: Bool = false
    var headerCSPValue: String = "default-src 'self';"
    var staticCacheEnabled: Bool = false
    var staticCacheExpires: String = "7d"
    var additionalServerDirectives: String = ""
    var additionalLocationDirectives: String = ""
    var additionalLocationBlocks: String = ""

    init() {}

    private enum CodingKeys: String, CodingKey {
        case workerProcesses, workerConnections, keepaliveTimeout
        case sendfileEnabled, tcpNopushEnabled, tcpNodelayEnabled
        case clientBodyTimeout, clientHeaderTimeout, sendTimeout
        case clientMaxBodySize, gzipEnabled, gzipMinLength, tryFilesRule
        case fastcgiConnectTimeout, fastcgiSendTimeout, fastcgiReadTimeout
        case fastcgiBufferSize, fastcgiBuffersCount, fastcgiBuffersSize
        case proxyConnectTimeout, proxySendTimeout, proxyReadTimeout
        case autoIndexEnabled, accessLogEnabled, errorLogLevel
        case headerXFrameOptionsEnabled, headerXFrameOptionsValue
        case headerXContentTypeOptionsEnabled
        case headerReferrerPolicyEnabled, headerReferrerPolicyValue
        case headerCSPEnabled, headerCSPValue
        case staticCacheEnabled, staticCacheExpires
        case additionalServerDirectives, additionalLocationDirectives, additionalLocationBlocks
    }

    init(from decoder: Decoder) throws {
        self.init()
        let container = try decoder.container(keyedBy: CodingKeys.self)
        workerProcesses = try container.decodeIfPresent(String.self, forKey: .workerProcesses) ?? workerProcesses
        workerConnections = try container.decodeIfPresent(Int.self, forKey: .workerConnections) ?? workerConnections
        keepaliveTimeout = try container.decodeIfPresent(Int.self, forKey: .keepaliveTimeout) ?? keepaliveTimeout
        sendfileEnabled = try container.decodeIfPresent(Bool.self, forKey: .sendfileEnabled) ?? sendfileEnabled
        tcpNopushEnabled = try container.decodeIfPresent(Bool.self, forKey: .tcpNopushEnabled) ?? tcpNopushEnabled
        tcpNodelayEnabled = try container.decodeIfPresent(Bool.self, forKey: .tcpNodelayEnabled) ?? tcpNodelayEnabled
        clientBodyTimeout = try container.decodeIfPresent(Int.self, forKey: .clientBodyTimeout) ?? clientBodyTimeout
        clientHeaderTimeout = try container.decodeIfPresent(Int.self, forKey: .clientHeaderTimeout) ?? clientHeaderTimeout
        sendTimeout = try container.decodeIfPresent(Int.self, forKey: .sendTimeout) ?? sendTimeout
        clientMaxBodySize = try container.decodeIfPresent(String.self, forKey: .clientMaxBodySize) ?? clientMaxBodySize
        gzipEnabled = try container.decodeIfPresent(Bool.self, forKey: .gzipEnabled) ?? gzipEnabled
        gzipMinLength = try container.decodeIfPresent(Int.self, forKey: .gzipMinLength) ?? gzipMinLength
        tryFilesRule = try container.decodeIfPresent(String.self, forKey: .tryFilesRule) ?? tryFilesRule
        fastcgiConnectTimeout = try container.decodeIfPresent(Int.self, forKey: .fastcgiConnectTimeout) ?? fastcgiConnectTimeout
        fastcgiSendTimeout = try container.decodeIfPresent(Int.self, forKey: .fastcgiSendTimeout) ?? fastcgiSendTimeout
        fastcgiReadTimeout = try container.decodeIfPresent(Int.self, forKey: .fastcgiReadTimeout) ?? fastcgiReadTimeout
        fastcgiBufferSize = try container.decodeIfPresent(String.self, forKey: .fastcgiBufferSize) ?? fastcgiBufferSize
        fastcgiBuffersCount = try container.decodeIfPresent(Int.self, forKey: .fastcgiBuffersCount) ?? fastcgiBuffersCount
        fastcgiBuffersSize = try container.decodeIfPresent(String.self, forKey: .fastcgiBuffersSize) ?? fastcgiBuffersSize
        proxyConnectTimeout = try container.decodeIfPresent(Int.self, forKey: .proxyConnectTimeout) ?? proxyConnectTimeout
        proxySendTimeout = try container.decodeIfPresent(Int.self, forKey: .proxySendTimeout) ?? proxySendTimeout
        proxyReadTimeout = try container.decodeIfPresent(Int.self, forKey: .proxyReadTimeout) ?? proxyReadTimeout
        autoIndexEnabled = try container.decodeIfPresent(Bool.self, forKey: .autoIndexEnabled) ?? autoIndexEnabled
        accessLogEnabled = try container.decodeIfPresent(Bool.self, forKey: .accessLogEnabled) ?? accessLogEnabled
        errorLogLevel = try container.decodeIfPresent(String.self, forKey: .errorLogLevel) ?? errorLogLevel
        headerXFrameOptionsEnabled = try container.decodeIfPresent(Bool.self, forKey: .headerXFrameOptionsEnabled) ?? headerXFrameOptionsEnabled
        headerXFrameOptionsValue = try container.decodeIfPresent(String.self, forKey: .headerXFrameOptionsValue) ?? headerXFrameOptionsValue
        headerXContentTypeOptionsEnabled = try container.decodeIfPresent(Bool.self, forKey: .headerXContentTypeOptionsEnabled) ?? headerXContentTypeOptionsEnabled
        headerReferrerPolicyEnabled = try container.decodeIfPresent(Bool.self, forKey: .headerReferrerPolicyEnabled) ?? headerReferrerPolicyEnabled
        headerReferrerPolicyValue = try container.decodeIfPresent(String.self, forKey: .headerReferrerPolicyValue) ?? headerReferrerPolicyValue
        headerCSPEnabled = try container.decodeIfPresent(Bool.self, forKey: .headerCSPEnabled) ?? headerCSPEnabled
        headerCSPValue = try container.decodeIfPresent(String.self, forKey: .headerCSPValue) ?? headerCSPValue
        staticCacheEnabled = try container.decodeIfPresent(Bool.self, forKey: .staticCacheEnabled) ?? staticCacheEnabled
        staticCacheExpires = try container.decodeIfPresent(String.self, forKey: .staticCacheExpires) ?? staticCacheExpires
        additionalServerDirectives = try container.decodeIfPresent(String.self, forKey: .additionalServerDirectives) ?? additionalServerDirectives
        additionalLocationDirectives = try container.decodeIfPresent(String.self, forKey: .additionalLocationDirectives) ?? additionalLocationDirectives
        additionalLocationBlocks = try container.decodeIfPresent(String.self, forKey: .additionalLocationBlocks) ?? additionalLocationBlocks
    }
}

struct DatabaseSettings: Codable {
    var rootPassword: String = "root"
    var databaseName: String = "development"
    var username: String = "devuser"
    var password: String = "devpassword"
    var maxConnections: Int = 150
    var queryCache: Bool = true

    init() {}

    private enum CodingKeys: String, CodingKey {
        case rootPassword, databaseName, username, password, maxConnections, queryCache
    }

    init(from decoder: Decoder) throws {
        self.init()
        let container = try decoder.container(keyedBy: CodingKeys.self)

        let decodedRoot = try container.decodeIfPresent(String.self, forKey: .rootPassword) ?? rootPassword
        rootPassword = Self.normalizeLegacyRootPassword(decodedRoot)
        databaseName = try container.decodeIfPresent(String.self, forKey: .databaseName) ?? databaseName
        username = try container.decodeIfPresent(String.self, forKey: .username) ?? username
        password = try container.decodeIfPresent(String.self, forKey: .password) ?? password
        maxConnections = try container.decodeIfPresent(Int.self, forKey: .maxConnections) ?? maxConnections
        queryCache = try container.decodeIfPresent(Bool.self, forKey: .queryCache) ?? queryCache
    }

    private static func normalizeLegacyRootPassword(_ value: String) -> String {
        let trimmed = value.trimmingCharacters(in: .whitespacesAndNewlines)
        if trimmed == "root'" {
            return "root"
        }
        return trimmed
    }
}

enum ProxyManagerMode: String, CaseIterable, Codable, Identifiable {
    case `internal`
    case external

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .internal:
            return "Use internal proxy container"
        case .external:
            return "Use external proxy"
        }
    }
}

struct ProxyManagerSettings: Codable {
    var mode: ProxyManagerMode = .internal
    var isEnabled: Bool = false
    var autoStartOnAppLaunch: Bool = true
    var httpPort: Int = 80
    var httpsPort: Int = 443
    var adminIp: String = ""
    var adminPort: Int = 81
    var adminEmail: String = ""
    var adminPassword: String = ""
    var useNamedVolumes: Bool = true
    var dataMountPath: String = NSHomeDirectory() + "/Docker/DockAMP/nginx-proxy-manager/data"
    var letsEncryptMountPath: String = NSHomeDirectory() + "/Docker/DockAMP/nginx-proxy-manager/letsencrypt"
    var cpus: String = ""
    var memoryLimit: String = ""

    init() {}

    private enum CodingKeys: String, CodingKey {
        case mode, isEnabled, autoStartOnAppLaunch, httpPort, httpsPort, adminIp, adminPort, adminEmail, adminPassword, useNamedVolumes, dataMountPath, letsEncryptMountPath, cpus, memoryLimit
    }

    init(from decoder: Decoder) throws {
        self.init()
        let container = try decoder.container(keyedBy: CodingKeys.self)
        mode = try container.decodeIfPresent(ProxyManagerMode.self, forKey: .mode) ?? mode
        isEnabled = try container.decodeIfPresent(Bool.self, forKey: .isEnabled) ?? isEnabled
        autoStartOnAppLaunch = try container.decodeIfPresent(Bool.self, forKey: .autoStartOnAppLaunch) ?? autoStartOnAppLaunch
        httpPort = try container.decodeIfPresent(Int.self, forKey: .httpPort) ?? httpPort
        httpsPort = try container.decodeIfPresent(Int.self, forKey: .httpsPort) ?? httpsPort
        adminIp = try container.decodeIfPresent(String.self, forKey: .adminIp) ?? adminIp
        adminPort = try container.decodeIfPresent(Int.self, forKey: .adminPort) ?? adminPort
        adminEmail = try container.decodeIfPresent(String.self, forKey: .adminEmail) ?? adminEmail
        adminPassword = try container.decodeIfPresent(String.self, forKey: .adminPassword) ?? adminPassword
        useNamedVolumes = try container.decodeIfPresent(Bool.self, forKey: .useNamedVolumes) ?? useNamedVolumes
        dataMountPath = try container.decodeIfPresent(String.self, forKey: .dataMountPath) ?? dataMountPath
        letsEncryptMountPath = try container.decodeIfPresent(String.self, forKey: .letsEncryptMountPath) ?? letsEncryptMountPath
        cpus = try container.decodeIfPresent(String.self, forKey: .cpus) ?? cpus
        memoryLimit = try container.decodeIfPresent(String.self, forKey: .memoryLimit) ?? memoryLimit
    }
}

enum ContainerStatus: String {
    case running = "running"
    case stopped = "stopped"
    case starting = "starting"
    case stopping = "stopping"
    case error = "error"
    case notCreated = "not_created"
}

struct ContainerInfo {
    let name: String
    let status: ContainerStatus
    let uptime: String?
    let image: String
    let ports: [String]
}

struct ContainerCenterPort: Identifiable, Hashable {
    var id: String { "\(hostPort):\(containerPort)/\(protocolName)" }
    let hostPort: String
    let containerPort: String
    let protocolName: String

    var label: String {
        "\(hostPort):\(containerPort)/\(protocolName)"
    }
}

struct ContainerCenterItem: Identifiable, Hashable {
    var id: String { name }
    let name: String
    let image: String
    let state: String
    let statusText: String
    let ports: [ContainerCenterPort]
    let isManaged: Bool
    let role: String?

    var isRunning: Bool {
        state == "running"
    }
}

struct ContainerCenterSnapshot {
    let managed: [ContainerCenterItem]
    let other: [ContainerCenterItem]
}

struct ComposeYAMLFile: Identifiable, Hashable {
    var id: String { name }
    let name: String
    let size: Int64
    let modified: Date
}

enum ImageUpdateStatus: String {
    case installed
    case missing
    case unverified

    var displayName: String {
        switch self {
        case .installed:
            return "Installed"
        case .missing:
            return "Missing"
        case .unverified:
            return "Not checked"
        }
    }
}

struct ManagedImageInfo: Identifiable, Hashable {
    let id: String
    let label: String
    let reference: String
    let usedBy: [String]
    let status: ImageUpdateStatus
    let localImageID: String?
}

struct DockerImageCleanupItem: Identifiable, Hashable {
    let id: String
    let repository: String
    let tag: String
    let imageID: String
    let size: String
    let createdSince: String

    var displayName: String {
        let name = "\(repository):\(tag)"
        return name == "<none>:<none>" ? shortImageID : name
    }

    var shortImageID: String {
        let normalized = imageID.replacingOccurrences(of: "sha256:", with: "")
        return String(normalized.prefix(12))
    }
}

struct DockerVolumeCleanupItem: Identifiable, Hashable {
    let id: String
    let name: String
    let driver: String
    let mountpoint: String
}

struct ContainerDirectoryListing: Hashable {
    let path: String
    let parent: String?
    let directories: [String]
}

struct LiveVisitorEntry: Identifiable, Hashable {
    var id: String { "\(ip)|\(userAgent)" }
    let ip: String
    let userAgent: String
    let method: String
    let path: String
    let status: String
    let lastSeenSecondsAgo: Int
    let requests: Int
}

struct LiveVisitorServerActivity: Identifiable, Hashable {
    let id: UUID
    let serverName: String
    let webPort: Int
    let containerName: String
    let status: ContainerStatus
    let rxRate: String
    let txRate: String
    let activeVisitors: [LiveVisitorEntry]
}
