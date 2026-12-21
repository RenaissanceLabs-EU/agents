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
  func flag(_ k: String) -> Bool { self[k] as? Bool == true }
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
  @Published var attach = false
  @Published var busy = false
  @Published var notice = ""
  @Published var loading = true
  private var process: Process?, input: Pipe?, host = "", key = "", generation = 0
  var runs: [Row] { state.list("runs") }
  var run: Row { runs.first { $0.str("name") == selected } ?? runs.first ?? [:] }
  var messages: [Row] { turns.filter { $0.str("thread") == thread } }
  var threads: [Row] {
    var seen = Set<String>()
    return turns.reversed().filter { seen.insert($0.str("thread")).inserted }
  }
  func newChat() {
    thread = UUID().uuidString
    draft = ""
    attach = false
  }
  func close() {
    generation += 1
    try? input?.fileHandleForWriting.close()
    input = nil
    process = nil
  }
  func start(_ name: String, file: String? = nil) async {
    close()
    let g = generation
    mode = name
    state = [:]
    turns = []
    selected = ""
    notice = ""
    loading = true
    busy = false
    newChat()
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
    p.arguments = args
    p.standardOutput = output
    p.standardInput = pipe
    process = p
    input = pipe
    do {
      try p.run()
      let line = try await output.fileHandleForReading.bytes.lines.first(where: { _ in true })
      guard g == generation else { return }
      let parts = (line ?? "").split(separator: " ")
      guard parts.count == 2, parts[0].hasPrefix("127.0.0.1:") else {
        throw Failure("The local harness could not start.")
      }
      host = "http://" + parts[0]
      key = String(parts[1])
      try await refresh()
      try await history()
      if let last = turns.last { thread = last.str("thread") }
      loading = false
      while g == generation {
        try await Task.sleep(for: .seconds(3))
        if g == generation { try await refresh() }
      }
    } catch {
      if g == generation {
        loading = false
        notice = error.localizedDescription
      }
    }
  }
  func request(_ path: String, _ body: Row? = nil) async throws -> Any {
    let g = generation
    var req = URLRequest(
      url: URL(string: host + path)!, cachePolicy: .reloadIgnoringLocalCacheData,
      timeoutInterval: 360)
    req.setValue(key, forHTTPHeaderField: "X-Session")
    if let body {
      req.httpMethod = "POST"
      req.setValue(host, forHTTPHeaderField: "Origin")
      req.setValue("application/json", forHTTPHeaderField: "Content-Type")
      req.httpBody = try JSONSerialization.data(withJSONObject: body)
    }
    let (bytes, response) = try await URLSession.shared.data(for: req)
    guard g == generation else { throw CancellationError() }
    let value = try JSONSerialization.jsonObject(with: bytes)
    guard (response as? HTTPURLResponse)?.statusCode == 200 else {
      throw Failure((value as? Row)?.str("error", "Request failed") ?? "Request failed")
    }
    return value
  }
  func history() async throws { turns = try await request("/threads") as? [Row] ?? [] }
  func refresh() async throws { state = try await request("/state") as? Row ?? [:] }
  func action(_ path: String, _ body: Row) {
    let g = generation
    Task {
      do {
        _ = try await request(path, body)
        try await refresh()
      } catch { if g == generation { notice = error.localizedDescription } }
    }
  }
  func send() {
    let q = draft.trimmingCharacters(in: .whitespacesAndNewlines)
    guard !busy, !loading, !q.isEmpty else { return }
    let history = messages.suffix(6).map { $0.str("question") + "\n" + reply($0) }.joined(
      separator: "\n")
    var data: Row = [
      "thread": thread, "turn": UUID().uuidString, "question": q, "history": history,
      "run": run.str("name"), "provider": provider,
    ]
    if q.lowercased().contains("widget") {
      data["history"] =
        history + "\nReply with a single fenced block starting with "
        + String(repeating: "`", count: 3)
        + "widget followed by JSON with title (string), measure (one of train, validation, gpu, throughput, step, hours, queue, allocation, reward), optional numeric threshold and boolean below. Close the fence. No code or tools."
    }
    if attach {
      var sample = run.filter {
        ["name", "step", "loss", "tokens_per_sec", "gpu", "status", "reward_value"].contains($0.key)
      }
      for field in ["train", "val", "reward"] {
        if let values = run[field] as? [[Double]] { sample[field] = Array(values.suffix(24)) }
      }
      data["snapshot"] = sample
    }
    let g = generation
    let providers = provider.split(separator: ",").map(String.init)
    draft = ""
    busy = true
    attach = false
    turns.append(data)
    for name in providers {
      let payload = data.merging(["provider": name]) { _, new in new }
      Task {
        do { _ = try await request("/ask", payload) } catch {
          if g == generation { notice = error.localizedDescription }
        }
        guard g == generation else { return }
        try? await self.history()
        if g == generation {
          pending -= 1
          busy = pending > 0
        }
      }
    }
    pending = providers.count
  }
  private var pending = 0
  func reply(_ row: Row) -> String {
    guard let r = try? JSONSerialization.jsonObject(with: Data(row.str("reply").utf8)) as? Row
    else { return busy ? "Working…" : "No reply recorded" }
    return r.str("text", r.str("error"))
  }
}

struct Workspace: View {
  @StateObject private var s = Session()
  @State private var tab = 0
  var body: some View {
    NavigationSplitView {
      List {
        Button {
          s.newChat()
        } label: {
          Label("New conversation", systemImage: "square.and.pencil")
        }.keyboardShortcut("n")
        Section("Workspace") {
          ForEach(["Training demo", "Alert replay", "Berzelius"], id: \.self) { name in
            Button {
              Task { await s.start(name) }
            } label: {
              Label(
                name,
                systemImage: name == "Berzelius"
                  ? "server.rack" : name == "Alert replay" ? "waveform.path.ecg" : "play.circle"
              )
              .foregroundStyle(s.mode == name ? Color.accentColor : Color.primary)
            }
          }
          Button {
            let folder = NSOpenPanel()
            folder.canChooseDirectories = true
            folder.canChooseFiles = false
            folder.message =
              "Choose a Renaissance Runs checkout to include archived runs in Berzelius."
            if folder.runModal() == .OK, let url = folder.url {
              guard
                FileManager.default.fileExists(atPath: url.path + "/curves/berzelius_curves.json")
              else {
                s.notice = "Choose a Runs checkout with curves/berzelius_curves.json"
                return
              }
              UserDefaults.standard.set(url.path, forKey: "runsFolder")
              Task { await s.start("Berzelius") }
            }
          } label: {
            Label("Connect Runs archive…", systemImage: "folder")
          }
          Button {
            let panel = NSOpenPanel()
            if panel.runModal() == .OK, let url = panel.url {
              Task { await s.start("Metrics file", file: url.path) }
            }
          } label: {
            Label("Open metrics…", systemImage: "doc.badge.plus")
          }
        }
        Section("Training runs") {
          ForEach(s.runs.indices, id: \.self) { i in
            let r = s.runs[i]
            Button {
              s.selected = r.str("name")
              s.attach = false
              if tab != 3 { tab = 0 }
            } label: {
              HStack {
                Circle().fill(r.str("status") == "running" ? Color.teal : Color.secondary).frame(
                  width: 7, height: 7)
                Text(r.str("name")).lineLimit(1)
                Spacer()
                if r.str("name") == s.run.str("name") { Image(systemName: "checkmark") }
              }
            }
          }
        }
        Section("Conversations") {
          ForEach(s.threads.indices, id: \.self) { i in
            let t = s.threads[i]
            Button(t.str("question")) {
              s.thread = t.str("thread")
              s.selected = t.str("run")
              s.attach = false
            }.lineLimit(1).fontWeight(s.thread == t.str("thread") ? .semibold : .regular)
          }
        }
      }.buttonStyle(.plain).navigationSplitViewColumnWidth(min: 190, ideal: 225, max: 340)
    } detail: {
      VStack(spacing: 0) {
        if !s.notice.isEmpty {
          HStack {
            Text(s.notice)
            Spacer()
            Button("Dismiss") { s.notice = "" }
          }.padding().background(.orange.opacity(0.13))
        }
        if s.loading {
          ProgressView("Starting local harness…").frame(maxWidth: .infinity, maxHeight: .infinity)
        } else if s.state.isEmpty {
          Button("Restart demo") { Task { await s.start("Training demo") } }
        } else {
          HSplitView {
            Conversation(s: s).frame(minWidth: 350, idealWidth: 530, maxHeight: .infinity)
            VStack {
              Picker("Inspect", selection: $tab) {
                Text("Run").tag(0)
                Text("Cluster").tag(1)
                Text("Alerts").tag(2)
                Text("Widgets").tag(3)
              }.labelsHidden().pickerStyle(.segmented)
              ScrollView { Inspector(s: s, tab: tab).padding(.top, 14) }
            }.padding(20).frame(minWidth: 335, idealWidth: 420, maxHeight: .infinity)
          }
        }
      }.navigationTitle("Renaissance Studio").navigationSubtitle(
        s.mode
          + (s.mode == "Training demo" || s.mode == "Alert replay" ? "  ·  Synthetic data" : ""))
    }.onChange(of: s.mode) { tab = 0 }.onAppear {
      Task {
        await s.start(CommandLine.arguments.contains("--berzelius") ? "Berzelius" : "Training demo")
      }
    }
    .onReceive(NotificationCenter.default.publisher(for: NSApplication.willTerminateNotification)) {
      _ in s.close()
    }
    .frame(minWidth: 950, minHeight: 600)
  }
}
struct Conversation: View {
  @ObservedObject var s: Session
  var body: some View {
    VStack {
      ScrollViewReader { proxy in
        ScrollView {
          VStack(alignment: .leading, spacing: 22) {
            if s.messages.isEmpty {
              Image(systemName: "waveform.path.ecg").font(.largeTitle).foregroundStyle(.tint)
              Text("What should we investigate?").font(
                .system(size: 28, weight: .medium, design: .serif))
              Text(
                "Select a run and attach a snapshot to share its latest metrics and up to 24 samples per curve with the selected provider."
              ).foregroundStyle(.secondary)
              ForEach(
                [
                  "How can I tell if training has stalled?", "Which checkpoint should I evaluate?",
                  "What could explain low GPU usage?",
                ], id: \.self
              ) { q in
                Button {
                  s.draft = q
                } label: {
                  Label(q, systemImage: "arrow.up.left")
                }.buttonStyle(.link)
              }
            }
            ForEach(s.messages.indices, id: \.self) { i in
              let m = s.messages[i]
              if i == 0 || s.messages[i - 1].str("turn") != m.str("turn") {
                Text(m.str("question")).padding(14).background(
                  .quaternary, in: RoundedRectangle(cornerRadius: 16)
                ).frame(maxWidth: .infinity, alignment: .trailing)
              }
              VStack(alignment: .leading, spacing: 8) {
                Text(m.str("provider").capitalized).font(.headline)
                Text(s.reply(m)).lineSpacing(4).textSelection(.enabled)
              }
            }
            Color.clear.frame(height: 1).id("end")
          }.frame(maxWidth: .infinity, alignment: .leading).padding(24)
        }.onChange(of: s.messages.last?.str("reply"), initial: true) { proxy.scrollTo("end") }
      }
      VStack(alignment: .leading, spacing: 12) {
        TextField("Ask about training…", text: $s.draft, axis: .vertical).lineLimit(2...8)
          .textFieldStyle(.plain).onSubmit { s.send() }
        if s.attach {
          Text(
            s.run.str("name") + " · step " + s.run.metric("step") + " · loss "
              + s.run.metric("loss")
          ).font(.caption)
        }
        HStack {
          Toggle(isOn: $s.attach) { Image(systemName: "paperclip") }.toggleStyle(.button).disabled(
            s.run.isEmpty
          ).help(
            "Share run name, step, status, loss, reward, throughput, GPU usage and last 24 points per curve"
          )
          Picker("Provider", selection: $s.provider) {
            Text("Codex").tag("codex")
            Text("Antigravity").tag("google")
            Text("Both agents").tag("codex,google")
          }.labelsHidden().fixedSize()
          Spacer()
          if s.busy { ProgressView().controlSize(.small) }
          Button {
            s.send()
          } label: {
            Image(systemName: "arrow.up")
          }.buttonStyle(.borderedProminent).keyboardShortcut(.return, modifiers: .command).disabled(
            s.busy || s.draft.isEmpty)
        }
      }.padding(16).background(.background, in: RoundedRectangle(cornerRadius: 18)).overlay(
        RoundedRectangle(cornerRadius: 18).stroke(.quaternary)
      ).padding([.horizontal, .bottom], 18)
    }.font(.system(size: 14))
  }
}

struct Inspector: View {
  @ObservedObject var s: Session
  let tab: Int
  var r: Row { s.run }
  var c: Row { s.state.obj("cluster") }
  var h: Row { s.state.obj("health") }
  var p: Row { c.obj("pressure").isEmpty ? s.state.obj("pressure") : c.obj("pressure") }
  var body: some View {
    VStack(alignment: .leading, spacing: 16) {
      if !c.isEmpty {
        Label(
          c.flag("connected")
            ? "Connected to Berzelius"
            : c.flag("checking") ? "Checking SSH…" : "Offline · readings may be stale",
          systemImage: "server.rack")
        if c.str("reason") == "session" {
          Button("Sign in via Terminal") { s.action("/login", [:]) }
        } else if !c.flag("connected") && !c.flag("checking") {
          Button("Retry connection") { s.action("/watch", ["action": "retry"]) }
        }
      }
      if tab == 0 {
        metrics
      } else if tab == 1 {
        cluster
      } else if tab == 2 {
        alerts
      } else {
        Widgets(s: s)
      }
    }.frame(maxWidth: .infinity, alignment: .leading)
  }
  @ViewBuilder var metrics: some View {
    if r.isEmpty {
      Text(s.state.str("error").isEmpty ? "No runs available" : s.state.str("error"))
    } else {
      Text(r.str("name")).font(.title2.bold())
      Text(r.str("status").capitalized).foregroundStyle(.secondary)
      HStack {
        stat("Step", "step")
        Spacer()
        if r["reward"] != nil { stat("Reward", "reward_value") } else { stat("Loss", "loss") }
        Spacer()
        if r["hours"] != nil {
          stat("GPU hours", "hours")
        } else {
          stat("Tokens/s", "tokens_per_sec")
        }
      }
      Divider()
      let series = r["reward"] == nil ? ["train", "val"] : ["reward"]
      Text(series.count == 1 ? "Reward" : "Loss by step").font(.headline)
      if series.contains(where: { !(r[$0] as? [[Double]] ?? []).isEmpty }) {
        Chart {
          ForEach(series, id: \.self) { k in
            let data = r[k] as? [[Double]] ?? []
            ForEach(data.indices, id: \.self) { i in
              if data[i].count >= 2 {
                LineMark(x: .value("Step", data[i][0]), y: .value("Value", data[i][1]))
                  .foregroundStyle(by: .value("Series", k == "val" ? "Validation" : k.capitalized))
              }
            }
          }
        }.chartYScale(domain: .automatic(includesZero: false)).frame(height: 205)
      } else {
        Text("Waiting for samples").foregroundStyle(.secondary)
      }
      Divider()
      Text("GPU utilization").font(.headline)
      let gpu = r["gpu"] as? [Double] ?? []
      if gpu.isEmpty { Text("No GPU samples").foregroundStyle(.secondary) }
      ForEach(gpu.indices, id: \.self) { i in
        HStack {
          Text("GPU \(i)")
          ProgressView(value: gpu[i], total: 100).tint(gpu[i] < 50 ? .orange : .teal)
          Text("\(Int(gpu[i]))%")
        }.monospacedDigit()
      }
      if c.flag("connected") && r.str("status") == "running" {
        Button("Sample GPUs once") { s.action("/gpu", ["job": r.str("job")]) }
      }
    }
  }
  func stat(_ label: String, _ k: String) -> some View {
    VStack(alignment: .leading) {
      Text(label).foregroundStyle(.secondary)
      Text(r.metric(k)).font(.title3.bold()).monospacedDigit()
    }
  }
  @ViewBuilder var cluster: some View {
    if p.isEmpty {
      Text("Select Berzelius for live cluster data or Alert replay for a synthetic queue.")
    }
    if let total = p.num("total"), total > 0, let busy = p.num("busy") {
      Text((busy / total).formatted(.percent.precision(.fractionLength(0))) + " allocated").font(
        .title.bold())
      ProgressView(value: busy, total: total)
      Text(p.metric("free") + " GPUs free · " + p.metric("blocked") + " unavailable")
    }
    ForEach(["pending", "running", "starts"], id: \.self) { k in
      let q = p.obj(k)
      if !q.isEmpty {
        Divider()
        Text(
          k == "starts"
            ? "Started in the past 24 hours"
            : k == "pending" ? "Waiting so far" : "Wait before launch · running"
        ).font(.headline)
        LabeledContent("Tasks", value: q.metric("count"))
        LabeledContent("Mean wait", value: duration(q.num("average")))
        LabeledContent("Median wait", value: duration(q.num("median")))
      }
    }
    if let limit = c.num("limit"), let used = c.num("used") {
      Divider()
      Text(c.str("account")).font(.headline)
      Text((limit - used).formatted() + " of " + limit.formatted() + " hours left")
    }
    ForEach(c.list("jobs").indices, id: \.self) { i in
      let job = c.list("jobs")[i]
      LabeledContent(job.str("owner") + " · " + job.str("name"), value: job.str("state"))
    }
  }
  func duration(_ seconds: Double?) -> String {
    guard let seconds else { return "—" }
    return Duration.seconds(seconds).formatted(
      .units(allowed: [.hours, .minutes, .seconds], maximumUnitCount: 2))
  }
  @ViewBuilder var alerts: some View {
    if s.mode == "Alert replay" {
      Text("Simulated training incidents").font(.headline)
      HStack {
        Button("Play") { s.action("/watch", ["action": "play"]) }
        Button("Reset") { s.action("/watch", ["action": "reset"]) }
      }
    } else if !c.isEmpty && !r.isEmpty {
      let job = r.str("job")
      let active = h.obj("jobs")[job] != nil
      Text(r.str("name")).font(.headline)
      Text("Monitoring continues after closing Studio. GPU checks use separate job steps.")
      if active {
        Button("Stop monitoring") { s.action("/watch", ["action": "stop", "job": job]) }
      } else if c.flag("connected") && r.str("status") == "running" {
        Button("Monitor loss and progress") { s.action("/watch", ["action": "start", "job": job]) }
        Button("Monitor including GPU usage") {
          s.action("/watch", ["action": "start", "job": job, "gpu": true])
        }
      }
    } else {
      Text("Open Alert replay for synthetic incidents or select a running job on Berzelius.")
    }
    if !h.isEmpty {
      Toggle(
        "Desktop notifications",
        isOn: Binding(
          get: { h.flag("desktop") },
          set: { s.action("/watch", ["action": "notify", "enabled": $0]) }))
      if h.list("events").isEmpty { Text("No alerts recorded").foregroundStyle(.secondary) }
      ForEach(h.list("events").indices, id: \.self) { i in
        let e = h.list("events")[i]
        Divider()
        Label(e.str("title"), systemImage: "waveform.path.ecg").font(.headline)
        Text(e.str("job") + " · " + e.str("resolution", "Active"))
        Text(e.obj("analysis").str("finding", e.str("evidence")))
        Text(e.obj("analysis").str("action", e.str("tip"))).foregroundStyle(.secondary)
      }
    }
  }
}

final class Delegate: NSObject, NSApplicationDelegate {
  func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool { true }
}
@main struct Studio: App {
  @NSApplicationDelegateAdaptor(Delegate.self) var delegate
  var body: some Scene {
    Window("Renaissance Studio", id: "studio") { Workspace() }.defaultSize(width: 1220, height: 800)
  }
}
