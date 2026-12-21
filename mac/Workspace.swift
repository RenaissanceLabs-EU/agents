import Charts
import SwiftUI

let accent = Color.indigo
func display(_ name: String) -> String {
  switch name {
  case "codex": return "Codex"
  case "google": return "Antigravity"
  case "codex,google": return "Both agents"
  default: return name
  }
}
extension Session {
  func tourMessages() {
    let scenarios = [
      (
        "Is Atlas still improving at step 1,800?",
        "**Most of the gain came early.**\n\nCompare the last two validation points against the cost of the next checkpoint. Keep the earlier checkpoint until a matched evaluation confirms an improvement.",
        0
      ),
      (
        "Should we roll back Cedar?",
        "**Inspect the batches first.** Loss jumped after step 1,200. Compare sequence lengths and gradient norms around the spike before rolling back.",
        1
      ),
      (
        "Why are the GPUs waiting?",
        "**All four GPUs slowed together.** Check input latency and synchronization barriers before replacing a device.",
        2
      ),
      (
        "How long should I budget for the queue?",
        "**Plan for a long tail.** Compare the median with the 90th percentile in Cluster. Holds and dependencies contribute to the observed wait.",
        0
      ),
      (
        "Which runs need attention?",
        "Open Alerts to compare the loss spike, stalled steps and reduced GPU activity. Check each local investigation before intervening.",
        1
      ),
    ]
    turns = scenarios.enumerated().map { i, item in
      let data = try? JSONSerialization.data(withJSONObject: ["text": item.1])
      return [
        "thread": String(i), "turn": String(i), "provider": "Example analysis", "question": item.0,
        "reply": String(decoding: data ?? Data(), as: UTF8.self),
        "run": runs.indices.contains(item.2) ? runs[item.2].str("name") : "",
      ] as Row
    }
    openChat(turns[0])
  }
  func chooseFile(_ archive: Bool) {
    let panel = NSOpenPanel()
    panel.canChooseDirectories = archive
    panel.canChooseFiles = !archive
    panel.message =
      archive
      ? "Select a Renaissance Runs checkout to include in Berzelius."
      : "Choose a JSONL training log."
    guard panel.runModal() == .OK, let url = panel.url else { return }
    if archive {
      guard FileManager.default.fileExists(atPath: url.path + "/curves/berzelius_curves.json")
      else {
        notice = "Choose a Runs checkout with curves/berzelius_curves.json."
        return
      }
      UserDefaults.standard.set(url.path, forKey: "runsFolder")
      Task { await start("Berzelius") }
    } else {
      Task { await start("Metrics file", file: url.path) }
    }
  }
}
struct Workspace: View {
  @StateObject private var s = Session()
  @State private var settings = false
  @AppStorage("appearance") var appearance = "System"
  var body: some View {
    NavigationSplitView {
      Sidebar(s: s, settings: $settings).navigationSplitViewColumnWidth(
        min: 200, ideal: 236, max: 330)
    } detail: {
      VStack(spacing: 0) {
        if !s.notice.isEmpty || !s.status.isEmpty {
          HStack {
            Text(s.status.isEmpty ? s.notice : s.status)
            Spacer()
            if s.status.isEmpty { Button("Dismiss") { s.notice = "" } }
          }.padding(10).background(.orange.opacity(0.1))
        }
        if s.loading {
          ProgressView("Opening " + s.mode + "…").frame(maxWidth: .infinity, maxHeight: .infinity)
        } else if s.failed {
          ContentUnavailableView {
            Label("Connection interrupted", systemImage: "bolt.slash")
          } description: {
            Text(
              "The local harness stopped responding. Your saved conversations remain on this Mac.")
          } actions: {
            Button("Reconnect") { s.reconnect() }.buttonStyle(.borderedProminent)
            Button("Open demo") { Task { await s.start("Training demo") } }
          }
        } else if s.mode == "Cluster overview" {
          ScrollView { Inspector(s: s).frame(maxWidth: 720).padding(30) }
        } else {
          HSplitView {
            Conversation(s: s).frame(
              minWidth: 360, idealWidth: 570, maxWidth: .infinity, maxHeight: .infinity)
            if s.inspect {
              VStack(spacing: 0) {
                Picker("Inspect", selection: $s.pane) {
                  Text("Run").tag(0)
                  Text("Cluster").tag(1)
                  Text(s.active.isEmpty ? "Alerts" : "Alerts · \(s.active.count)").tag(2)
                  Text("Widgets").tag(3)
                }.labelsHidden().pickerStyle(.segmented).padding(16)
                ScrollView { Inspector(s: s).padding(.horizontal, 21).padding(.bottom, 24) }.id(
                  s.pane)
              }.frame(minWidth: 350, idealWidth: 410, maxHeight: .infinity).background(
                .quaternary.opacity(0.25))
            }
          }
        }
      }.navigationTitle(
        s.mode == "Cluster overview"
          ? "Cluster overview"
          : String((s.messages.first?.str("question") ?? "New conversation").prefix(50))
      )
      .navigationSubtitle(
        s.mode
          + (s.mode == "Training demo" || s.mode == "Alert replay" || s.showcase
            ? " · Synthetic data" : "")
      )
      .toolbar {
        ToolbarItemGroup(placement: .primaryAction) {
          if s.mode != "Cluster overview" {
            Button {
              s.show(1)
            } label: {
              Label(
                s.state.obj("cluster").flag("connected")
                  ? "Connected"
                  : s.state.obj("cluster").flag("checking")
                    ? "Checking" : s.mode == "Berzelius" ? "Offline" : "Cluster",
                systemImage: "server.rack")
            }.help("Cluster overview")
            Button {
              s.show(2)
            } label: {
              Image(systemName: s.active.isEmpty ? "bell" : "bell.badge.fill").foregroundStyle(
                s.active.isEmpty ? Color.primary : Color.orange)
            }.help("Run alerts")
            Button {
              withAnimation(.easeOut(duration: 0.16)) { s.inspect.toggle() }
            } label: {
              Image(systemName: "sidebar.right")
            }.keyboardShortcut("i", modifiers: [.command, .option]).help("Toggle inspector")
          }
        }
      }
    }
    .tint(accent).preferredColorScheme(
      appearance == "System" ? nil : appearance == "Dark" ? .dark : .light
    )
    .onAppear { s.boot() }
    .onReceive(NotificationCenter.default.publisher(for: NSApplication.willTerminateNotification)) {
      _ in s.close()
    }
    .sheet(isPresented: $settings) { Preferences(s: s, appearance: $appearance) }
    .sheet(item: $s.component) { item in ComponentPanel(s: s, shelf: s.shelf, item: item) }
    .sheet(item: $s.proposal) { tile in Pin(s: s, tile: tile) }
    .frame(minWidth: 970, minHeight: 625)
  }
}
struct NavStyle: ButtonStyle {
  func makeBody(configuration: Configuration) -> some View {
    NavItem(content: configuration.label, pressed: configuration.isPressed)
  }
  private struct NavItem: View {
    let content: ButtonStyleConfiguration.Label
    let pressed: Bool
    @State var hover = false
    var body: some View {
      content.font(.system(size: 13)).foregroundStyle(.primary).padding(.horizontal, 10).frame(
        maxWidth: .infinity, minHeight: 31, alignment: .leading
      ).background(
        Color.primary.opacity(pressed ? 0.1 : hover ? 0.055 : 0),
        in: RoundedRectangle(cornerRadius: 8)
      ).contentShape(Rectangle()).onHover { hover = $0 }
    }
  }
}
struct Sidebar: View {
  @ObservedObject var s: Session
  @Binding var settings: Bool
  @FocusState var search: Bool
  var body: some View {
    VStack(alignment: .leading, spacing: 10) {
      HStack {
        Image(nsImage: NSApp.applicationIconImage).resizable().frame(width: 27, height: 27)
        Text("Renaissance").font(.title3.weight(.semibold))
        Spacer()
        Button {
          settings = true
        } label: {
          Image(systemName: "slider.horizontal.3")
        }.buttonStyle(.plain).help("Workspace settings").keyboardShortcut(",", modifiers: .command)
      }.padding(.horizontal, 14).padding(.top, 12)
      HStack {
        Image(systemName: "magnifyingglass")
        TextField("Find runs or chats", text: $s.query).textFieldStyle(.plain).focused($search)
        if !s.query.isEmpty {
          Button {
            s.query = ""
          } label: {
            Image(systemName: "xmark.circle.fill")
          }.buttonStyle(.plain)
        } else {
          Button("⌘F") { search = true }.keyboardShortcut("f").buttonStyle(.plain)
        }
      }.foregroundStyle(.secondary).padding(8).background(
        .quaternary, in: RoundedRectangle(cornerRadius: 9)
      ).padding(.horizontal, 12)
      Button {
        s.newChat()
        s.prompt("")
      } label: {
        Label("New conversation", systemImage: "square.and.pencil").frame(
          maxWidth: .infinity, alignment: .leading
        ).padding(6)
      }.controlSize(.large).padding(.horizontal, 12).keyboardShortcut("n").disabled(
        s.showcase || s.mode == "Cluster overview")
      ScrollView {
        LazyVStack(alignment: .leading, spacing: 2) {
          if s.query.isEmpty {
            Group {
              category("Workspace")
              ForEach(
                [
                  "Berzelius", "Journal", "Training demo", "Alert replay", "Studio tour",
                  "Cluster overview",
                ], id: \.self
              ) { name in
                let glyph = [
                  "Berzelius": "server.rack", "Journal": "book.closed",
                  "Training demo": "play.circle", "Alert replay": "waveform.path.ecg",
                  "Studio tour": "rectangle.on.rectangle", "Cluster overview": "square.grid.3x3",
                ]
                Button {
                  Task { await s.start(name) }
                } label: {
                  Label(name, systemImage: glyph[name] ?? "circle").frame(
                    maxWidth: .infinity, alignment: .leading
                  ).contentShape(Rectangle())
                }.background(
                  s.mode == name ? accent.opacity(0.13) : Color.clear,
                  in: RoundedRectangle(cornerRadius: 8))
              }
              Menu {
                Button("Open metrics file…") { s.chooseFile(false) }
                Button("Connect Runs archive…") { s.chooseFile(true) }
              } label: {
                Label(
                  s.mode == "Metrics file" ? s.lastFileName : "Open local data",
                  systemImage: "folder.badge.plus")
              }.menuStyle(.borderlessButton).padding(.horizontal, 10).frame(height: 31)
            }
          }
          Group {
            if !s.runs.isEmpty { category("Training runs") }
            ForEach(
              Array(s.runs.enumerated()).filter {
                matches($0.element.str("name") + " " + $0.element.str("job"))
              }, id: \.offset
            ) { _, r in
              Button {
                s.select(r)
              } label: {
                HStack {
                  Circle().fill(
                    r.str("status") == "running"
                      ? Color.teal
                      : r.str("status") == "failed" ? Color.orange : Color.secondary.opacity(0.55)
                  ).frame(width: 7, height: 7)
                  Text(r.str("name")).lineLimit(1).truncationMode(.middle)
                  Spacer()
                  Spark(
                    values: ((r["reward"] ?? r["train"]) as? [[Double]] ?? []).compactMap {
                      $0.last
                    }
                  ).frame(width: 39, height: 16)
                }.contentShape(Rectangle())
              }.help(r.str("name") + " · " + r.str("status")).background(
                r.str("name") == s.run.str("name") ? accent.opacity(0.12) : Color.clear,
                in: RoundedRectangle(cornerRadius: 8))
            }
          }
          Group {
            if !s.threads.isEmpty { category(s.showcase ? "Examples" : "Conversations") }
            ForEach(s.threads.filter { matches($0.str("question")) }, id: \.selfID) { row in
              Button {
                s.openChat(row)
              } label: {
                HStack {
                  Text(row.str("question")).lineLimit(1)
                  Spacer()
                  if s.pendingThreads.contains(row.str("thread")) {
                    ProgressView().controlSize(.mini)
                  }
                }.contentShape(Rectangle())
              }.background(
                row.str("thread") == s.thread ? Color.secondary.opacity(0.15) : Color.clear,
                in: RoundedRectangle(cornerRadius: 8))
            }
          }
        }.padding(.horizontal, 10).padding(.bottom, 16).buttonStyle(NavStyle())
      }
    }.frame(maxHeight: .infinity)
  }
  func category(_ text: String) -> some View {
    Text(text).font(.system(size: 12, weight: .medium)).foregroundStyle(.secondary).padding(
      .horizontal, 10
    ).padding(.top, 13).padding(.bottom, 5)
  }
  func matches(_ text: String) -> Bool {
    s.query.isEmpty || text.localizedCaseInsensitiveContains(s.query)
  }
}
extension Dictionary where Key == String, Value == Any { var selfID: String { str("thread") } }
struct Spark: View {
  let values: [Double]
  var body: some View {
    Canvas { ctx, size in
      guard let lo = values.min(), let hi = values.max(), values.count > 1 else { return }
      var line = Path()
      for (i, y) in values.enumerated() {
        let pt = CGPoint(
          x: Double(i) / Double(values.count - 1) * size.width,
          y: 1 + (hi - y) / max(1e-10, hi - lo) * (size.height - 2))
        if i == 0 { line.move(to: pt) } else { line.addLine(to: pt) }
      }
      ctx.stroke(line, with: .color(accent), lineWidth: 1.3)
    }
  }
}
struct Preferences: View {
  @ObservedObject var s: Session
  @Binding var appearance: String
  @Environment(\.dismiss) var dismiss
  @State private var project = UserDefaults.standard.string(forKey: "project") ?? ""
  @State private var account = UserDefaults.standard.string(forKey: "account") ?? ""
  @State private var extra = UserDefaults.standard.string(forKey: "extraProvider") ?? ""
  @State private var reviewer = UserDefaults.standard.string(forKey: "investigator") ?? ""
  @State private var warning = ""
  var body: some View {
    Form {
      Text("Workspace settings").font(.title2.bold())
      Picker("Appearance", selection: $appearance) {
        ForEach(["System", "Light", "Dark"], id: \.self) { Text($0) }
      }.pickerStyle(.segmented)
      TextField("Experiment project", text: $project)
      TextField("Slurm account", text: $account)
      TextField("Extra provider", text: $extra, prompt: Text("ollama:model or api:model"))
      TextField("Alert reviewer", text: $reviewer, prompt: Text("codex, google or ollama:model"))
      Text(
        "Use the Alerts tab to opt into automatic reviews. Changing project or account switches histories. Existing watches continue in their original workspace."
      ).font(.caption).foregroundStyle(.secondary)
      if let path = UserDefaults.standard.string(forKey: "runsFolder") {
        Text(path).lineLimit(1).truncationMode(.middle)
        Button("Disconnect archive") {
          UserDefaults.standard.removeObject(forKey: "runsFolder")
          dismiss()
          s.reconnect()
        }
      }
      if !warning.isEmpty { Text(warning).foregroundStyle(.orange) }
      HStack {
        Button("Cancel") { dismiss() }.keyboardShortcut(.cancelAction)
        Spacer()
        Button("Apply and reconnect") {
          guard
            [project, account].allSatisfy({
              $0.isEmpty
                || $0.range(of: "^[A-Za-z0-9][A-Za-z0-9_.-]{0,119}$", options: .regularExpression)
                  != nil
            }),
            [extra, reviewer].allSatisfy({
              $0.isEmpty
                || $0.range(
                  of: "^((google|codex)(:[^ ,]+)?|(ollama|api):[^ ,]+)$",
                  options: .regularExpression) != nil
            })
          else {
            warning = "Check the identifiers and provider formats."
            return
          }
          for (k, v) in [
            "project": project, "account": account, "extraProvider": extra,
            "investigator": reviewer,
          ] { UserDefaults.standard.set(v, forKey: k) }
          s.provider = "codex"
          dismiss()
          Task { await s.start(s.mode, file: s.filePath) }
        }.disabled(!s.pendingThreads.isEmpty).keyboardShortcut(.defaultAction)
      }
    }.padding(26).frame(width: 480)
  }
}
