import Charts
import SwiftUI

typealias Row = [String: Any]
extension Dictionary where Key == String, Value == Any {
  func str(_ k: String, _ fallback: String = "") -> String {
    if let s = self[k] as? String { return s }
    return (self[k] as? NSNumber)?.stringValue ?? fallback
  }
  func obj(_ k: String) -> Row { self[k] as? Row ?? [:] }
  func list(_ k: String) -> [Row] { self[k] as? [Row] ?? [] }
  func flag(_ k: String) -> Bool { (self[k] as? NSNumber)?.boolValue == true }
  func num(_ k: String) -> Double? { (self[k] as? NSNumber)?.doubleValue }
  func metric(_ k: String) -> String {
    num(k)?.formatted(.number.precision(.fractionLength(0...3))) ?? "—"
  }
}

struct Failure: LocalizedError {
  let errorDescription: String?
  init(_ text: String) { errorDescription = text }
}

@MainActor final class Session: ObservableObject {
  @Published var state = Row()
  @Published var turns = [Row]()
  @Published var mode = "Training demo"
  @Published var selected = ""
  @Published var thread = ""
  @Published var draft = ""
  @Published var provider = "codex"
  @Published var snapshot: Row?
  @Published var pane = 0
  @Published var inspect = true
  @Published var status = ""
  @Published var failed = false
  @Published var promptFocus = 0
  @Published var proposal: Tile?
  @Published var component: Component?
  @Published var editingComponent: Component?
  let shelf = ComponentShelf()
  @Published var query = ""
  @Published var sampleInfo = ""
  @Published var pendingThreads = Set<String>()
  var busy: Bool { pendingThreads.contains(thread) }
  var showcase: Bool { mode == "Studio tour" }
  var health: Row { state.obj("health") }
  var pressure: Row {
    state.obj("pressure").isEmpty ? state.obj("cluster").obj("pressure") : state.obj("pressure")
  }
  var active: [Row] { health.list("events").filter { $0["end"] == nil } }
  var filePath: String?
  var started = false
  private var transport = URLSession(configuration: .ephemeral)
  func show(_ index: Int) {
    pane = index
    inspect = true
  }
  func prompt(_ text: String) {
    draft = text
    promptFocus += 1
  }
  func select(_ row: Row) {
    selected = row.str("name")
    snapshot = nil
    sampleInfo = ""
    if pane != 3 { show(0) }
  }
  func capture() {
    guard !run.isEmpty else { return }
    var sample = run.filter {
      [
        "source", "name", "status", "job", "step", "loss", "val_loss", "tokens_per_sec", "gpu",
        "allocated", "hours", "sampled", "reward_value", "kl_value", "final_nll",
      ].contains($0.key)
    }
    for field in ["train", "val", "reward", "kl"] {
      if let values = run[field] as? [[Double]] { sample[field] = Array(values.suffix(24)) }
    }
    snapshot = sample
  }
  func openChat(_ row: Row) {
    editingComponent = nil
    thread = row.str("thread")
    selected = row.str("run")
    snapshot = nil
    draft = ""
    if showcase { show(thread == "3" ? 1 : thread == "4" ? 2 : 0) }
  }
  var lastFileName: String { filePath.map { URL(fileURLWithPath: $0).lastPathComponent } ?? "" }
  func reconnect() { Task { await start(mode, file: filePath, resume: true) } }
  #if STUDIO_TEST
    var helperPID: Int32? { process?.processIdentifier }
    func testInterrupt() -> Int32? {
      let pid = helperPID
      process?.terminate()
      return pid
    }
  #endif
  func boot() {
    guard !started else { return }
    started = true
    Task {
      await start(CommandLine.arguments.contains("--berzelius") ? "Berzelius" : "Training demo")
    }
  }

  @Published var notice = ""
  @Published var loading = true
  private var process: Process?, input: Pipe?, outputPipe: Pipe?, host = "", key = "",
    generation = 0
  var runs: [Row] {
    let all = state.list("runs")
    guard mode == "Berzelius" else { return all }
    func rank(_ row: Row) -> Int {
      switch row.str("status") {
      case "running": return 0
      case "archived": return 3
      default: return (row["train"] as? [[Double]] ?? []).isEmpty ? 2 : 1
      }
    }
    return all.sorted { rank($0) < rank($1) }
  }
  var run: Row { runs.first { $0.str("name") == selected } ?? runs.first ?? [:] }
  var messages: [Row] { turns.filter { $0.str("thread") == thread } }
  var threads: [Row] {
    var seen = Set<String>()
    return turns.reversed().filter { seen.insert($0.str("thread")).inserted }
  }
  func newChat() {
    editingComponent = nil
    thread = UUID().uuidString
    draft = ""
    snapshot = nil
  }
  func close() {
    generation += 1
    try? input?.fileHandleForWriting.close()
    input = nil
    outputPipe = nil
    process = nil
    transport.invalidateAndCancel()
    host = ""
    key = ""
  }
  func start(_ name: String, file: String? = nil, resume: Bool = false) async {
    close()
    let g = generation
    failed = false
    notice = ""
    status = ""
    filePath = file
    loading = true
    pendingThreads.removeAll()
    if !resume {
      mode = name
      state = [:]
      turns = []
      selected = ""
      query = ""
      sampleInfo = ""
      newChat()
      show(name == "Alert replay" ? 2 : name == "Cluster overview" ? 1 : 0)
    }
    var restarts = 0
    while g == generation {
      do {
        try await launch(name, file, g)
        guard generation == g else { return }
        let readyAt = Date()
        var misses = 0
        while generation == g {
          do {
            try await refresh()
            if loading {
              if showcase {
                tourMessages()
              } else if mode != "Cluster overview" {
                try await history()
                if !resume && restarts == 0, let last = turns.last { openChat(last) }
              }
              loading = false
            }
            status = ""
            misses = 0
            try await Task.sleep(for: .seconds(3))
            if !loading && Date().timeIntervalSince(readyAt) > 30 { restarts = 0 }
          } catch {
            guard generation == g else { return }
            misses += 1
            if misses >= 4 || process?.isRunning != true { throw error }
            status = "Reconnecting to Studio…"
            try await Task.sleep(for: .milliseconds(200 * misses))
          }
        }
      } catch {
        guard generation == g else { return }
        try? input?.fileHandleForWriting.close()
        if process?.isRunning == true { process?.terminate() }
        transport.invalidateAndCancel()
        host = ""
        key = ""
        loading = true
        pendingThreads.removeAll()
        restarts += 1
        if restarts > 2 {
          status = ""
          failed = true
          loading = false
          notice = "Studio could not reconnect. " + error.localizedDescription
          return
        }
        status = "Restarting the local harness…"
        try? await Task.sleep(for: .milliseconds(400 * restarts))
      }
    }
  }
  private func launch(_ name: String, _ file: String?, _ g: Int) async throws {
    let config = URLSessionConfiguration.ephemeral
    config.urlCache = nil
    config.connectionProxyDictionary = [:]
    transport = URLSession(configuration: config)
    let p = Process()
    let output = Pipe()
    let pipe = Pipe()
    p.executableURL = Bundle.main.url(forAuxiliaryExecutable: "renaissance")
    var env = ProcessInfo.processInfo.environment
    env["RL_NATIVE_SESSION"] = "1"
    env["PATH"] =
      "/opt/homebrew/bin:/usr/local/bin:" + NSHomeDirectory() + "/.local/bin:"
      + (env["PATH"] ?? "/usr/bin:/bin")
    p.environment = env
    var args = ["studio", "--no-open"]
    switch name {
    case "Studio tour": args += ["--showcase"]
    case "Cluster overview": args += ["--cluster-only"]
    case "Journal": break
    case "Berzelius":
      args += ["--berzelius"]
      if let folder = UserDefaults.standard.string(forKey: "runsFolder"),
        FileManager.default.fileExists(atPath: folder + "/curves/berzelius_curves.json")
      {
        args += ["--archive", folder]
      }
    case "Alert replay": args += ["--replay", "--project", "practice"]
    case "Metrics file": args += ["--metrics", file!]
    default: args += ["--demo"]
    }
    let defaults = UserDefaults.standard
    for (flag, k) in [
      ("--project", "project"), ("--account", "account"), ("--provider", "extraProvider"),
      ("--investigator", "investigator"),
    ] {
      if let value = defaults.string(forKey: k), !value.isEmpty, !showcase,
        name != "Cluster overview"
      {
        if flag == "--account" && name != "Berzelius"
          || flag == "--project" && name == "Alert replay"
        {
          continue
        }
        args += [flag, value]
      }
    }
    p.currentDirectoryURL = FileManager.default.homeDirectoryForCurrentUser
    p.arguments = args
    p.standardOutput = output
    p.standardInput = pipe
    process = p
    input = pipe
    outputPipe = output
    try p.run()
    let timeout = Task { @MainActor in
      try? await Task.sleep(for: .seconds(15))
      if !Task.isCancelled && g == generation && p.isRunning && host.isEmpty { p.terminate() }
    }
    defer { timeout.cancel() }
    let line = try await output.fileHandleForReading.bytes.lines.first(where: { _ in true })
    guard g == generation else { return }
    let parts = (line ?? "").split(separator: " ")
    guard parts.count == 2, parts[0].hasPrefix("127.0.0.1:") else {
      throw Failure("The local harness could not start.")
    }
    host = "http://" + parts[0]
    key = String(parts[1])
  }
  func request(_ path: String, _ body: Row? = nil) async throws -> Any {
    let g = generation
    guard !host.isEmpty else { throw Failure("Harness is restarting.") }
    let session = key
    var req = URLRequest(
      url: URL(string: host + path)!, cachePolicy: .reloadIgnoringLocalCacheData,
      timeoutInterval: path == "/ask" ? 360 : path == "/state" ? 6 : 35)
    req.setValue(key, forHTTPHeaderField: "X-Session")
    if let body {
      req.httpMethod = "POST"
      req.setValue(host, forHTTPHeaderField: "Origin")
      req.setValue("application/json", forHTTPHeaderField: "Content-Type")
      req.httpBody = try JSONSerialization.data(withJSONObject: body)
    }
    let (bytes, response) = try await transport.data(for: req)
    guard g == generation && key == session else { throw CancellationError() }
    let value = try JSONSerialization.jsonObject(with: bytes)
    guard (response as? HTTPURLResponse)?.statusCode == 200 else {
      throw Failure((value as? Row)?.str("error", "Request failed") ?? "Request failed")
    }
    return value
  }
  private var historyVersion = 0
  func history() async throws {
    historyVersion += 1
    let v = historyVersion
    let rows = try await request("/threads") as? [Row] ?? []
    if v == historyVersion { turns = rows }
  }
  private var refreshID = 0
  func refresh() async throws {
    refreshID += 1
    let current = refreshID
    let fresh = try await request("/state") as? Row ?? [:]
    if current == refreshID { state = fresh }
  }
  func action(_ path: String, _ body: Row) {
    let g = generation
    Task {
      do {
        _ = try await request(path, body)
        if path == "/login" {
          notice = "Complete authentication in Terminal. Studio will reconnect automatically."
        }
        if path == "/gpu" { sampleInfo = "GPU sample received" }
        try await refresh()
      } catch {
        if g == generation {
          sampleInfo = ""
          notice = error.localizedDescription
        }
      }
    }
  }
  func context(for provider: String) -> String {
    let rows = messages.filter { row in
      row.str("provider") == provider && !row.flag("attached") && response(row)["text"] != nil
    }
    return String(
      rows.suffix(8).map { "Q: " + $0.str("question") + "\nA: " + reply($0) }.joined(
        separator: "\n"
      ).suffix(3600))
  }
  func send() {
    let q = draft.trimmingCharacters(in: .whitespacesAndNewlines)
    guard !busy, !loading, !failed, !showcase, !q.isEmpty else { return }
    let revision = editingComponent
    let build =
      revision != nil
      || (q.localizedCaseInsensitiveContains("widget")
        && !q.localizedCaseInsensitiveContains("chart widget"))
    editingComponent = nil
    let widget =
      q.localizedCaseInsensitiveContains("widget")
      || messages.last.map { !Tile.proposals(reply($0)).isEmpty } == true
    var data: Row = [
      "thread": thread, "turn": UUID().uuidString, "question": q,
      "run": run.str("name"), "provider": provider,
    ]
    if let snapshot {
      data["snapshot"] = snapshot
      data["attached"] = 1
    }
    let g = generation
    let providers = provider.split(separator: ",").map(String.init)
    draft = ""
    let chat = thread
    pendingThreads.insert(chat)
    snapshot = nil
    let token = key
    var remaining = providers.count
    for name in providers {
      let history = context(for: name) + (widget ? "\n" + Tile.instructions : "")
      var payload = data.merging(["provider": name, "history": history]) { _, new in new }
      if build {
        payload["buildWidget"] = true
        if let revision { payload["widgetSource"] = revision.html }
      }
      turns.append(payload)
      Task { [payload] in
        guard g == generation && key == token else { return }
        do { _ = try await request("/ask", payload) } catch {
          if g == generation && key == token { notice = error.localizedDescription }
        }
        guard g == generation && key == token else { return }
        try? await self.history()
        if g == generation && key == token {
          remaining -= 1
          if remaining == 0 { pendingThreads.remove(chat) }
        }
      }
    }
  }
  func response(_ row: Row) -> Row {
    (try? JSONSerialization.jsonObject(with: Data(row.str("reply").utf8)) as? Row) ?? [:]
  }
  func reply(_ row: Row) -> String {
    guard let r = try? JSONSerialization.jsonObject(with: Data(row.str("reply").utf8)) as? Row
    else { return pendingThreads.contains(row.str("thread")) ? "Working…" : "No reply recorded" }
    return r.str("text", r.str("error"))
  }
}

#if !STUDIO_TEST
  final class Delegate: NSObject, NSApplicationDelegate {
    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool { true }
  }
  @main struct Studio: App {
    @NSApplicationDelegateAdaptor(Delegate.self) var delegate
    var body: some Scene {
      Window("Renaissance Studio", id: "studio") { Workspace() }.defaultSize(
        width: 1220, height: 800)
    }
  }

#endif
