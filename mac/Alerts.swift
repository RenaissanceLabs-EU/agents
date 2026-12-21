import SwiftUI

struct Alerts: View {
  @ObservedObject var s: Session
  @State private var gpu = false
  var h: Row { s.health }
  var replay: Bool { s.mode == "Alert replay" }
  func op(_ name: String, _ extras: Row = [:]) {
    s.action("/watch", extras.merging(["action": name]) { _, b in b })
  }
  func binding(_ name: String, _ on: Bool) -> Binding<Bool> {
    Binding(get: { on }, set: { op(name, ["enabled": $0]) })
  }
  var body: some View {
    if h.isEmpty {
      ContentUnavailableView(
        "No monitors", systemImage: "waveform.path.ecg",
        description: Text(
          "Select Berzelius for live monitoring or Alert replay for simulated incidents."))
    } else {
      HStack {
        Stat("Watched", String(h.obj("jobs").count))
        Stat("Active", String(s.active.count))
        Stat("Resolved", String(h.list("events").count - s.active.count))
      }
      let link = h.obj("link")
      if !link.isEmpty {
        Label(link.str("title"), systemImage: "wifi.exclamationmark").foregroundStyle(.orange)
        Text(link.str("tip"))
        Text("Last reading " + stamp(h.num("last")) + " · Retry " + stamp(h.num("next"))).font(
          .caption)
        Button(replay ? "Restore connection" : "Retry now") { op(replay ? "reconnect" : "retry") }
      }
      if replay { controls }
      if s.mode == "Berzelius" {
        let job = s.run.str("job")
        if s.run.str("status") == "running", h.obj("jobs")[job] == nil {
          Text(s.run.str("name")).font(.headline)
          Toggle("Include GPU samples", isOn: $gpu)
          Text(
            "Background monitoring continues after closing Studio. GPU checks create overlapping Slurm steps."
          ).font(.caption).foregroundStyle(.secondary)
          Button("Monitor job") { op("start", ["job": job, "gpu": gpu]) }.disabled(
            !s.state.obj("cluster").flag("connected"))
        }
        Toggle("Desktop notifications", isOn: binding("notify", h.flag("desktop")))
      }
      if !s.showcase {
        if !h.str("investigator").isEmpty || !h.str("model").isEmpty {
          Toggle(
            "Automatic review · " + display(h.str("model", h.str("investigator"))),
            isOn: binding("investigator", !h.str("model").isEmpty))
          Text("Sends the alert type and recent numbers to the reviewer once per incident.").font(
            .caption)
        } else {
          Text("Set an alert reviewer in workspace settings to enable agent investigations.").font(
            .caption
          ).foregroundStyle(.secondary)
        }
      }
      if !h.obj("jobs").isEmpty {
        Divider()
        Text(h.flag("background") ? "Watching in background" : "Watched runs").font(.headline)
        ForEach(h.obj("jobs").keys.sorted(), id: \.self) { job in
          let run = s.runs.first { $0.str("job") == job }
          let watch = h.obj("jobs").obj(job)
          HStack {
            Button {
              if let run { s.select(run) }
            } label: {
              VStack(alignment: .leading) {
                Text(run?.str("name") ?? job).lineLimit(1)
                Text(
                  watch.flag("finished")
                    ? "Ended" : "Step " + watch.metric("step") + (watch.flag("gpu") ? " · GPU" : "")
                ).font(.caption).foregroundStyle(.secondary)
              }
            }.buttonStyle(.plain)
            Spacer()
            Spark(values: watch[watch.flag("gpu") ? "gpu_history" : "steps"] as? [Double] ?? [])
              .frame(width: 58, height: 22)
            if s.mode == "Berzelius" { Button("Stop") { op("stop", ["job": job]) } }
          }
        }
      }
      if h.list("events").isEmpty { Text("No alerts recorded").foregroundStyle(.secondary) }
      ForEach(Array(h.list("events").enumerated()), id: \.offset) { _, event in
        Divider()
        let analysis = event.obj("analysis")
        let run = s.runs.first { $0.str("job") == event.str("job") }
        Label(
          event.str("title"),
          systemImage: event["end"] == nil ? "exclamationmark.triangle" : "checkmark.circle"
        ).font(.headline).foregroundStyle(event["end"] == nil ? Color.orange : Color.primary)
        Text(
          (run?.str("name") ?? event.str("job")) + " · " + stamp(event.num("start")) + " · "
            + event.str("resolution", "Active")
        ).font(.caption)
        Text(event.str("evidence"))
        if !analysis.isEmpty && analysis.str("finding") != event.str("evidence") {
          Text(analysis.str("finding"))
        }
        Text(analysis.str("action", event.str("tip"))).foregroundStyle(.secondary)
        if !analysis.str("status").isEmpty {
          Text("Agent review · " + analysis.str("status")).bold()
          Text(analysis.str("report")).textSelection(.enabled)
        }
        if let run, !s.showcase {
          Button("Discuss with agent") {
            s.select(run)
            s.capture()
            s.prompt(
              "Investigate this alert — " + event.str("title") + ". " + event.str("evidence"))
          }
        }
      }
    }
  }
  var controls: some View {
    let tick = Int(h.num("tick") ?? 0)
    return VStack(alignment: .leading, spacing: 12) {
      Text("Simulation · \(tick*3) of 66 minutes").font(.headline)
      ProgressView(value: Double(tick), total: 22)
      HStack {
        Button(h.flag("playing") ? "Pause" : tick == 22 ? "Replay" : "Play") { op("play") }
          .buttonStyle(.borderedProminent)
        Button("+3 min") { op("step") }.disabled(tick >= 22)
        Button(tick < 15 ? "Jump to alerts" : "Recovery") { op(tick < 15 ? "faults" : "finish") }
          .disabled(tick >= 22)
      }.disabled(!h.obj("link").isEmpty)
      HStack {
        Menu("Simulate outage") {
          Button("Expired SSH") { op("session") }
          Button("Network loss") { op("network") }
          Button("Slurm outage") { op("scheduler") }
        }
        Button("Reset") { op("reset") }
      }
    }
  }
}
