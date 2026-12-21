import Charts
import SwiftUI

func duration(_ seconds: Double?) -> String {
  guard let seconds else { return "—" }
  return Duration.seconds(seconds).formatted(
    .units(allowed: [.hours, .minutes, .seconds], maximumUnitCount: 2))
}
func stamp(_ seconds: Double?) -> String {
  guard let seconds else { return "—" }
  return seconds < 100000
    ? duration(seconds)
    : Date(timeIntervalSince1970: seconds).formatted(date: .omitted, time: .standard)
}
struct Stat: View {
  let label: String, value: String
  init(_ label: String, _ value: String) {
    self.label = label
    self.value = value
  }
  var body: some View {
    VStack(alignment: .leading, spacing: 4) {
      Text(label).font(.caption).foregroundStyle(.secondary)
      Text(value).monospacedDigit().font(.system(size: 19, weight: .semibold)).lineLimit(1)
        .minimumScaleFactor(0.65)
    }.frame(maxWidth: .infinity, alignment: .leading)
  }
}
struct Inspector: View {
  @ObservedObject var s: Session
  var c: Row { s.state.obj("cluster") }
  var body: some View {
    VStack(alignment: .leading, spacing: 17) {
      if !c.isEmpty {
        HStack {
          Circle().fill(c.flag("connected") ? Color.teal : Color.orange).frame(width: 7, height: 7)
          Text(
            c.flag("connected")
              ? "Berzelius  ·  " + stamp(c.num("updated"))
              : c.flag("checking") ? "Checking SSH…" : "Offline · cached readings"
          ).font(.callout)
          Spacer()
          if !s.state.flag("capacityOnly") && !c.flag("connected") && !c.flag("checking") {
            if c.str("reason") == "session" {
              Button("Sign in") { s.action("/login", [:]) }
            } else {
              Button("Retry") { s.action("/watch", ["action": "retry"]) }
            }
          }
        }
        if !c.str("explanation").isEmpty { Text(c.str("explanation")).foregroundStyle(.secondary) }
      }
      if !s.state.str("error").isEmpty { Text(s.state.str("error")).foregroundStyle(.orange) }
      switch s.pane {
      case 0: RunPanel(s: s)
      case 1: Cluster(s: s)
      case 2: Alerts(s: s)
      default: Widgets(s: s)
      }
    }.frame(maxWidth: .infinity, alignment: .leading)
  }
}
struct RunPanel: View {
  @ObservedObject var s: Session
  var r: Row { s.run }
  @State var recent = false
  var body: some View {
    if r.isEmpty {
      ContentUnavailableView(
        "No runs yet", systemImage: "waveform.path.ecg",
        description: Text(
          s.mode == "Journal"
            ? "Select an experiment project in settings to load its journal."
            : "Select a workspace or open a JSONL file."))
    } else {
      VStack(alignment: .leading, spacing: 6) {
        Menu {
          ForEach(Array(s.runs.enumerated()), id: \.offset) { _, row in
            Button(row.str("name")) { s.select(row) }
          }
        } label: {
          Text(r.str("name")).font(.title2.bold()).lineLimit(2)
        }.menuStyle(.borderlessButton)
        Text(
          [
            r.str("status").capitalized, r.str("job").isEmpty ? "" : "#" + r.str("job"),
            r.str("node"), r.str("stage"), r.str("date"),
            r.num("elapsed") == nil ? "" : duration(r.num("elapsed")),
          ].filter { !$0.isEmpty }.joined(separator: " · ")
        ).foregroundStyle(.secondary).textSelection(.enabled)
      }
      HStack {
        Stat("Step", r.metric("step"))
        if r["reward"] != nil {
          Stat("Reward", r.metric("reward_value"))
        } else {
          Stat("Train loss", r.metric("loss"))
        }
        if r.num("hours") != nil {
          Stat("GPU hours", r.metric("hours"))
        } else {
          Stat("Tokens/s", r.metric("tokens_per_sec"))
        }
      }
      Divider()
      HStack {
        Text(r["reward"] == nil ? "Loss by step" : "Reward by step").font(.headline)
        Spacer()
        Picker("Range", selection: $recent) {
          Text("All").tag(false)
          Text("Last 50").tag(true)
        }.pickerStyle(.segmented).labelsHidden().frame(width: 122)
      }
      Curve(r: r, recent: recent).id(r.str("name") + String(recent))
      if r.num("val_loss") != nil { LabeledContent("Validation loss", value: r.metric("val_loss")) }
      if r.num("final_nll") != nil {
        LabeledContent("Final validation NLL", value: r.metric("final_nll"))
      }
      if r.num("kl_value") != nil { LabeledContent("KL divergence", value: r.metric("kl_value")) }
      Divider()
      Devices(s: s)
      if !s.showcase {
        Divider()
        Button("Discuss this run", systemImage: "bubble.left.and.bubble.right") {
          s.capture()
          s.prompt("What should I check next for this run?")
        }.controlSize(.large)
        if s.mode == "Berzelius" && r.str("status") == "running" {
          Button(
            s.health.obj("jobs")[r.str("job")] != nil ? "View monitoring" : "Set up monitoring"
          ) { s.show(2) }
        }
      }
    }
  }
}
struct Curve: View {
  let r: Row, recent: Bool
  @State private var cursor: Double?
  var series: [(String, [[Double]])] {
    let reward = r["reward"] != nil
    let all = (r[reward ? "reward" : "train"] as? [[Double]] ?? []).filter { $0.count == 2 }
    let train = Array(all.suffix(recent ? 50 : all.count))
    let val = (r["val"] as? [[Double]] ?? []).filter { $0.count == 2 }
    let other =
      recent ? (train.isEmpty ? Array(val.suffix(50)) : val.filter { $0[0] >= train[0][0] }) : val
    return [(reward ? "Reward" : "Training", train), ("Validation", other)].filter { !$0.1.isEmpty }
  }
  var body: some View {
    let curves = series
    if curves.isEmpty {
      Text("Waiting for reported samples").foregroundStyle(.secondary)
    } else {
      Chart {
        ForEach(curves, id: \.0) { label, points in
          ForEach(Array(points.enumerated()), id: \.offset) { _, point in
            LineMark(x: .value("Step", point[0]), y: .value("Value", point[1])).foregroundStyle(
              by: .value("Series", label)
            ).lineStyle(StrokeStyle(lineWidth: 2))
            if points.count == 1 || label == "Validation" && points.count < 30 {
              PointMark(x: .value("Step", point[0]), y: .value("Value", point[1])).foregroundStyle(
                by: .value("Series", label)
              ).symbolSize(19)
            }
          }
        }
        if let cursor { RuleMark(x: .value("Step", cursor)).foregroundStyle(.secondary) }
      }.chartForegroundStyleScale(range: [accent, Color.orange]).chartYScale(
        domain: .automatic(includesZero: false)
      ).frame(height: 205)
        .chartOverlay { proxy in
          GeometryReader { geo in
            Color.clear.contentShape(Rectangle()).onContinuousHover { phase in
              if case .active(let location) = phase, let frame = proxy.plotFrame,
                geo[frame].contains(location)
              {
                cursor = proxy.value(atX: location.x - geo[frame].minX, as: Double.self)
              } else {
                cursor = nil
              }
            }
          }
        }
      if let cursor {
        Text(
          curves.compactMap { key, points in
            points.min { abs($0[0] - cursor) < abs($1[0] - cursor) }.map {
              key + " " + $0[1].formatted() + " at " + $0[0].formatted()
            }
          }.joined(separator: "  ·  ")
        ).monospacedDigit().font(.caption)
      } else {
        Text(
          curves.map { "\($0.1.count) " + $0.0.lowercased() + " samples" }.joined(separator: " · ")
        ).foregroundStyle(.secondary).font(.caption)
      }
    }
  }
}
struct Devices: View {
  @ObservedObject var s: Session
  var body: some View {
    let r = s.run
    let gpu = r["gpu"] as? [Double] ?? []
    let vram = r["vram"] as? [[Double]] ?? []
    HStack {
      Text("GPU utilization").font(.headline)
      Spacer()
      if !gpu.isEmpty {
        Text("\(Int((gpu.reduce(0,+)/Double(gpu.count)).rounded()))% average").foregroundStyle(
          .secondary)
      }
    }
    if gpu.isEmpty { Text("No GPU samples reported").foregroundStyle(.secondary) }
    ForEach(Array(gpu.enumerated()), id: \.offset) { i, value in
      VStack(alignment: .leading, spacing: 4) {
        HStack {
          Text("GPU \(i)")
          ProgressView(value: value, total: 100).tint(value < 50 ? .orange : .teal)
          Text("\(Int(value))%")
        }.monospacedDigit()
        if vram.indices.contains(i), vram[i].count >= 2 {
          Text(String(format: "%.1f / %.1f GiB", vram[i][0] / 1024, vram[i][1] / 1024)).font(
            .caption
          ).foregroundStyle(.secondary)
        }
      }
    }
    if r["allocated"] != nil {
      Text(r.metric("allocated") + " allocated · " + r.str("source", "Slurm")).foregroundStyle(
        .secondary)
    }
    if s.state.obj("cluster").flag("connected") && r.str("status") == "running" {
      Button("Sample GPUs once") {
        s.sampleInfo = "Sampling…"
        s.action("/gpu", ["job": r.str("job")])
      }
      Text("Runs one overlapping Slurm step. " + s.sampleInfo).font(.caption).foregroundStyle(
        .secondary)
    }
    if s.mode == "Berzelius" && r.num("sampled") != nil {
      Text("Sampled " + stamp(r.num("sampled"))).font(.caption)
    }
  }
}
struct Cluster: View {
  @ObservedObject var s: Session
  var p: Row { s.pressure }
  var c: Row { s.state.obj("cluster") }
  @State var team = false
  var body: some View {
    if p.isEmpty {
      Text(
        c.isEmpty
          ? "Choose Berzelius for live data or Alert replay for a simulated queue."
          : "Waiting for queue information."
      ).foregroundStyle(.secondary)
    }
    if let total = p.num("total"), total > 0, let busy = p.num("busy") {
      HStack {
        Stat("Allocated", (busy / total).formatted(.percent.precision(.fractionLength(1))))
        Stat("GPUs", p.metric("total"))
        Stat("Nodes", p.metric("nodes"))
      }
      Capacity(layout: p["layout"] as? [[Any]] ?? [])
      HStack {
        Label(p.metric("busy") + " allocated", systemImage: "square.fill").foregroundStyle(accent)
        Text(p.metric("free") + " free")
        Text(p.metric("blocked") + " unavailable")
      }.font(.caption)
      if p.num("updated") != nil {
        Text("Capacity updated " + stamp(p.num("updated"))).font(.caption)
      }
    }
    ForEach(["pending", "running", "starts"], id: \.self) { k in
      let q = p.obj(k)
      if !q.isEmpty {
        Divider()
        Text(
          k == "starts"
            ? "Time to start · last 24 hours"
            : k == "pending" ? "Pending · wait so far" : "Running · wait before launch"
        ).font(.headline)
        HStack {
          Stat("Tasks", q.metric("count"))
          Stat("Mean", duration(q.num("average")))
          Stat("Median", duration(q.num("median")))
        }
        if q.num("samples") != nil && q.num("samples") != q.num("count") {
          Text(q.metric("samples") + " tasks with valid timestamps").font(.caption)
        }
        if k == "starts" {
          let counts = q["buckets"] as? [Int] ?? []
          let bins = ["<5m", "5–30m", "30–60m", "1–4h", "4–24h", "≥1d"]
          Chart {
            ForEach(Array(counts.prefix(6).enumerated()), id: \.offset) { i, n in
              BarMark(x: .value("Wait", bins[i]), y: .value("Tasks", n)).foregroundStyle(accent)
                .cornerRadius(3).annotation(position: .top) { Text(String(n)).font(.caption2) }
            }
          }.chartYAxis(.hidden).frame(height: 125).padding(.top, 13)
          LabeledContent("90th percentile", value: duration(q.num("p90")))
          Text("Includes holds, dependencies and array limits.").font(.caption).foregroundStyle(
            .secondary)
        }
      }
    }
    if !p.obj("reasons").isEmpty {
      DisclosureGroup("Why tasks are waiting") {
        ForEach(p.obj("reasons").keys.sorted(), id: \.self) { key in
          LabeledContent(key, value: p.obj("reasons").metric(key))
        }
      }
    }
    if !c.isEmpty && !s.state.flag("capacityOnly") { project }
  }
  var project: some View {
    let mine = c.list("jobs").filter { $0.str("owner") == c.str("user") }
    let jobs = c.list("jobs").filter { ($0.str("owner") != c.str("user")) == team }
    return VStack(alignment: .leading, spacing: 14) {
      Divider()
      Text(c.str("account", "Project allocation")).font(.headline)
      if let limit = c.num("limit"), limit > 0, let used = c.num("used") {
        Text((limit - used).formatted() + " of " + limit.formatted() + " hours left")
        ProgressView(value: min(used, limit), total: limit)
        Text(
          "Rolling 30 days · " + c.metric("used") + " h used · " + c.metric("mine") + " h by you"
        ).font(.caption)
      } else {
        Text("Allocation unavailable").foregroundStyle(.secondary)
      }
      HStack {
        Stat("Running", String(mine.filter { $0.str("state") == "RUNNING" }.count))
        Stat("Queued", String(mine.filter { $0.str("state") == "PENDING" }.count))
        Stat(
          "Your GPUs",
          String(
            Int(
              s.runs.filter { $0.str("status") == "running" }.reduce(0) {
                $0 + ($1.num("allocated") ?? 0)
              })))
      }
      Picker("Jobs", selection: $team) {
        Text("My jobs").tag(false)
        Text("Teammates").tag(true)
      }.pickerStyle(.segmented).labelsHidden()
      if jobs.isEmpty { Text("No visible jobs").foregroundStyle(.secondary) }
      ForEach(Array(jobs.enumerated()), id: \.offset) { _, job in
        Button {
          if !team, let run = s.runs.first(where: { $0.str("job") == job.str("job") }) {
            s.select(run)
          }
        } label: {
          VStack(alignment: .leading, spacing: 5) {
            Text(job.str("name")).bold()
            Text(job.str("job") + " · " + job.str("owner") + " · " + job.str("state")).font(
              .caption)
            Text(
              job.str("state") == "PENDING"
                ? "Waiting " + duration(job.num("wait")) + " · " + job.str("reason")
                  + " · Estimate " + job.str("start")
                : "Queued " + duration(job.num("wait")) + " · " + job.str("left") + " left"
            ).foregroundStyle(.secondary).font(.caption)
          }
        }.buttonStyle(.plain)
      }
    }
  }
}
struct Capacity: View {
  let layout: [[Any]]
  var body: some View {
    let values = layout.flatMap { row -> [Int] in
      guard row.count == 3, let total = row[0] as? Int, let busy = row[1] as? Int else { return [] }
      return (0..<total).map { $0 < busy ? 1 : row[2] as? Bool == true ? 0 : 2 }
    }
    Canvas { ctx, size in
      let columns = max(1, Int(ceil(sqrt(Double(values.count) * size.width / size.height))))
      let w = size.width / Double(columns)
      let h = size.height / max(1, ceil(Double(values.count) / Double(columns)))
      for (i, v) in values.enumerated() {
        let rect = CGRect(
          x: Double(i % columns) * w, y: Double(i / columns) * h, width: max(w - 1, 1),
          height: max(h - 1, 1))
        ctx.fill(
          Path(roundedRect: rect, cornerRadius: 1),
          with: .color(v == 1 ? accent : v == 0 ? Color.secondary.opacity(0.16) : .orange))
      }
    }.frame(height: 120).help("Each square is one GPU. Orange indicates unavailable capacity.")
  }
}
