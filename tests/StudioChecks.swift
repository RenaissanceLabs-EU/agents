import Foundation
import SwiftUI
import WebKit

@main struct StudioChecks {
  @MainActor static func main() async throws {
    let proposed = Tile.proposals(
      """
      ```widget
      [{"measure":"train","window":2,"smoothing":2,"style":"area"},{"measure":"gpu","below":true,"threshold":70},{"measure":"shell"}]
      ```
      """)
    precondition(proposed.count == 2)
    let data = try JSONEncoder().encode(proposed)
    let tiles = try JSONDecoder().decode([Tile].self, from: data)
    precondition(tiles[0].style == "area" && tiles[1].below)
    let run: Row = [
      "train": [[1.0, 4.0], [2.0, 2.0], [3.0, 1.0]], "val": [[2.0, 2.5], [5.0, 3.0]],
      "name": "test", "step": 3, "private": "secret",
    ]
    precondition(tiles[0].samples(run, pressure: [:]) == [[2, 3], [3, 1.5]])
    precondition(Measure.gap.samples(run, pressure: [:]) == [[2, 0.5]])
    let app = Session()
    app.thread = "demo"
    let row: Row = [
      "thread": "demo", "provider": "codex", "question": "hello", "reply": #"{"text":"answer"}"#,
    ]
    app.turns = [
      row, row.merging(["provider": "google", "question": "other"]) { _, v in v },
      row.merging(["attached": 1, "question": "sensitive"]) { _, v in v },
    ]
    precondition(app.context(for: "codex") == "Q: hello\nA: answer")
    precondition(app.context(for: "google") == "Q: other\nA: answer")
    app.state = ["runs": [run]]
    app.capture()
    app.state = [:]
    precondition(app.snapshot?.str("step") == "3" && app.snapshot?["private"] == nil)
    app.newChat()
    precondition(app.snapshot == nil && app.messages.isEmpty)
    print("Widget, history and attachment checks passed")
    guard CommandLine.arguments.contains("--integration") else { return }
    try await componentChecks()
    app.boot()
    app.boot()
    try await ready(app)
    precondition(app.runs.count >= 3)
    app.draft = "keep this draft"
    let old = app.testInterrupt()
    for _ in 0..<120 {
      try await Task.sleep(for: .milliseconds(100))
      if app.helperPID != nil && app.helperPID != old && !app.loading && !app.failed { break }
    }
    precondition(
      app.helperPID != nil && app.helperPID != old && !app.loading && !app.failed
        && app.draft == "keep this draft")
    for name in ["Alert replay", "Studio tour", "Training demo"] {
      Task { await app.start(name) }
      try await Task.sleep(for: .milliseconds(100))
      try await ready(app)
      precondition(app.mode == name && !app.runs.isEmpty)
      if app.showcase { precondition(app.messages.count == 1 && app.turns.count == 5) }
      if name == "Alert replay" {
        _ = try await app.request("/watch", ["action": "faults"])
        try await app.refresh()
        precondition(app.active.count == 3)
        _ = try await app.request("/watch", ["action": "network"])
        try await app.refresh()
        precondition(app.health.obj("link").str("reason") == "network")
        _ = try await app.request("/watch", ["action": "reconnect"])
        _ = try await app.request("/watch", ["action": "finish"])
        try await app.refresh()
        precondition(app.active.isEmpty)
      }
    }
    app.close()
    print("Startup, helper restart, workspace switch, incidents and reconnect passed")
  }
  @MainActor static func ready(_ app: Session) async throws {
    for _ in 0..<120 where app.loading { try await Task.sleep(for: .milliseconds(100)) }
    precondition(!app.loading && !app.failed, app.notice)
  }
  @MainActor static func componentChecks() async throws {
    _ = NSApplication.shared
    let mock = """
      <title>Custom calculator</title>
      <script>
      window.onStudioData=d=>{let blocked=false; try{parent.document.body.innerText="wrong"}catch{blocked=true}
      studio.save({result:d.step*7,isolated:blocked})}
      </script>
      """
    var sources = [mock]
    if let folder = ProcessInfo.processInfo.environment["STUDIO_WIDGET_FIXTURES"] {
      for name in ["new-codex", "agy-second", "new-google"] {
        let file = folder + "/" + name + ".txt"
        if FileManager.default.fileExists(atPath: file) {
          sources.append(try String(contentsOfFile: file, encoding: .utf8))
        }
      }
    }
    for (i, source) in sources.enumerated() {
      var item = Component.parse(source, author: "test")!
      if i > 0 {
        item.html += """
          <script>addEventListener('load',()=>{
           const input=document.querySelector('input[type=range],input[type=number]');
           if(!input)throw Error('Missing numeric control');
           const original=document.body.innerText;
           input.value=Number(input.value)+1;
           input.dispatchEvent(new Event('input',{bubbles:true}));
           input.dispatchEvent(new Event('change',{bubbles:true}));
           setTimeout(()=>studio.save({changed:original!==document.body.innerText}),250);
          });</script>
          """
      }
      var problem = ""
      let bridge = ComponentSurface.Bridge(item, Binding(get: { problem }, set: { problem = $0 }))
      let web = ComponentSurface.make(bridge)
      defer {
        ComponentSurface.dismantleNSView(web, coordinator: bridge)
        UserDefaults.standard.removeObject(forKey: item.storageKey)
      }
      bridge.refresh(web, ["step": 6])
      var ok = false
      for _ in 0..<90 {
        try await Task.sleep(for: .milliseconds(100))
        let saved = UserDefaults.standard.string(forKey: item.storageKey) ?? "{}"
        let row = try JSONSerialization.jsonObject(with: Data(saved.utf8)) as! Row
        if i == 0 ? row.flag("isolated") && row.num("result") == 42 : row.flag("changed") {
          ok = true
          break
        }
      }
      print("Component", item.title, ok, problem)
      if !ok || !problem.isEmpty { throw Failure("Widget did not respond. " + problem) }
    }
  }
}
