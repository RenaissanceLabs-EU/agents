import Charts
import SwiftUI

// A widget describes data bindings. It never contains executable code.
enum Measure: String, Codable, CaseIterable {
  case train, validation, gpu, throughput, step, hours, queue, allocation, reward, kl, wait, memory,
    gap, free
  var title: String {
    switch self {
    case .train: return "Training loss"
    case .validation: return "Validation loss"
    case .gpu: return "GPU utilization (%)"
    case .throughput: return "Tokens per second"
    case .step: return "Training step"
    case .hours: return "GPU hours"
    case .queue: return "Pending tasks"
    case .allocation: return "Cluster allocation (%)"
    case .reward: return "Reward"
    case .kl: return "KL divergence"
    case .wait: return "Median queue wait (min)"
    case .memory: return "GPU memory used (%)"
    case .gap: return "Validation minus training loss"
    case .free: return "Free GPUs"
    }
  }
  func samples(_ run: Row, pressure: Row) -> [[Double]] {
    switch self {
    case .wait: return pressure.obj("starts").num("median").map { [[0, $0 / 60]] } ?? []
    case .free: return pressure.num("free").map { [[0, $0]] } ?? []
    case .memory:
      return (run["vram"] as? [[Double]] ?? []).enumerated().compactMap { i, v in
        guard v.count == 2, v[1] > 0 else { return nil }
        return [Double(i), v[0] * 100 / v[1]]
      }
    case .gap:
      let train = Measure.train.samples(run, pressure: pressure)
      return Measure.validation.samples(run, pressure: pressure).compactMap { v in
        guard let t = train.last(where: { $0[0] == v[0] }) else { return nil }
        return [v[0], v[1] - t[1]]
      }
    case .train, .validation, .reward, .kl:
      let k = self == .validation ? "val" : rawValue
      return (run[k] as? [[Double]] ?? []).filter { $0.count == 2 }
    case .gpu:
      return (run["gpu"] as? [Double] ?? []).enumerated().map { [Double($0.offset), $0.element] }
    case .queue: return pressure.obj("pending").num("count").map { [[0, $0]] } ?? []
    case .allocation:
      guard let t = pressure.num("total"), t > 0, let b = pressure.num("busy") else { return [] }
      return [[0, b / t * 100]]
    default:
      return run.num(self == .throughput ? "tokens_per_sec" : rawValue).map { [[0, $0]] } ?? []
    }
  }
}
struct Tile: Codable, Identifiable {
  var id = UUID()
  var title = ""
  var measure = Measure.train
  var threshold: Double?
  var below = false
  var thread: String?
  var style: String?
  var window: Int?
  var smoothing: Int?
  func samples(_ run: Row, pressure: Row) -> [[Double]] {
    let data = measure.samples(run, pressure: pressure)
    guard ![Measure.gpu, .memory].contains(measure) else { return data }
    let span = min(50, max(1, smoothing ?? 1))
    let points =
      span == 1
      ? data
      : data.indices.map { i -> [Double] in
        let rows = data[max(0, i - span + 1)...i]
        return [data[i][0], rows.reduce(0) { $0 + $1[1] } / Double(rows.count)]
      }
    return Array(points.suffix(max(1, window ?? data.count)))
  }
  static let instructions = """
    For a widget request, output one JSON object or array of up to four objects in a ```widget fence. Supported keys are title (string), measure (one of train, validation, gpu, throughput, step, hours, queue, allocation, reward, kl, wait, memory, gap, free), optional numeric threshold, boolean below, style (line, bars, area, number), window (number of recent points from 1 to 480) and smoothing (moving average of 1 to 50 points). GPU and memory are device percentages, wait is the median wait in minutes for recent starts, gap is validation minus training loss at shared steps. Example {"title":"GPU utilization","measure":"gpu","below":true,"threshold":70}. The app binds live data. Never invent readings or execute tools. Explain limitations for unsupported requests.
    """
  static func proposals(_ text: String) -> [Tile] {
    let blocks = text.components(separatedBy: "```")
    let candidates =
      blocks.count == 1
      ? [text] : blocks.enumerated().filter { $0.offset % 2 == 1 }.map { $0.element }
    var items = [Tile]()
    for candidate in candidates {
      let raw = candidate.trimmingCharacters(in: .whitespacesAndNewlines).replacingOccurrences(
        of: "^(widget|json)\\s*", with: "", options: .regularExpression)
      guard let json = try? JSONSerialization.jsonObject(with: Data(raw.utf8)) else { continue }
      for obj in (json as? [Row]) ?? [json as? Row ?? [:]] {
        guard let m = Measure(rawValue: obj.str("measure")), items.count < 4 else { continue }
        let threshold = obj.num("threshold")
        if let threshold, !threshold.isFinite || abs(threshold) > 1e12 { continue }
        items.append(
          Tile(
            title: String(obj.str("title", m.title).prefix(70)), measure: m, threshold: threshold,
            below: obj.flag("below"),
            style: ["line", "bars", "area", "number"].first { $0 == obj.str("style") },
            window: (obj["window"] as? Int).map { min(480, max(1, $0)) },
            smoothing: (obj["smoothing"] as? Int).map { min(50, max(1, $0)) }))
      }
    }
    return items
  }
}
struct TileBody: View {
  @ObservedObject var s: Session
  let item: Tile
  var body: some View {
    VStack(alignment: .leading, spacing: 9) {
      let pressure = s.state.obj("cluster").obj("pressure")
      let data = item.samples(
        s.run, pressure: pressure.isEmpty ? s.state.obj("pressure") : pressure)
      if let value = data.last?.last {
        let reading =
          [Measure.gpu, .memory].contains(item.measure)
          ? data.map { $0[1] }.reduce(0, +) / Double(data.count) : value
        let warning = item.threshold.map { item.below ? reading < $0 : reading > $0 } ?? false
        Text(
          reading.formatted(.number.precision(.fractionLength(0...4)))
            + ([Measure.gpu, .memory].contains(item.measure) ? " average" : "")
        ).font(.title2.bold()).foregroundStyle(warning ? Color.orange : Color.primary)
        if let t = item.threshold {
          Text(
            (warning ? "Outside target · " : "Highlight ") + (item.below ? "below " : "above ")
              + t.formatted())
        }
        if let n = item.smoothing, n > 1, ![Measure.gpu, .memory].contains(item.measure) {
          Text("\(n)-point moving average").font(.caption).foregroundStyle(.secondary)
        }
        if data.count > 1 && item.style != "number" {
          Chart {
            ForEach(data.indices, id: \.self) { i in
              if (item.style == nil && [Measure.gpu, .memory].contains(item.measure))
                || item.style == "bars"
              {
                BarMark(x: .value("Index", data[i][0]), y: .value("Value", data[i][1]))
                  .foregroundStyle(accent)
              } else {
                if item.style == "area" {
                  AreaMark(x: .value("Step", data[i][0]), y: .value("Reading", data[i][1]))
                    .foregroundStyle(accent.opacity(0.13))
                }
                LineMark(x: .value("Step", data[i][0]), y: .value("Reading", data[i][1]))
                  .foregroundStyle(item.measure == .validation ? Color.orange : accent)
              }
            }
            if let t = item.threshold { RuleMark(y: .value("Limit", t)).foregroundStyle(.orange) }
          }.chartYScale(
            domain: .automatic(includesZero: [Measure.gpu, .memory].contains(item.measure))
          ).frame(height: 125)
        }
      } else {
        Text("No samples for this selection")
      }

    }.frame(maxWidth: .infinity, alignment: .leading)
  }
}
struct Widgets: View {
  @ObservedObject var s: Session
  @AppStorage("studio.widgets.1") var saved = Data()
  var body: some View {
    let tiles = (try? JSONDecoder().decode([Tile].self, from: saved)) ?? []
    let visible = tiles.filter { $0.thread == nil || $0.thread == s.thread }
    VStack(alignment: .leading, spacing: 16) {
      HStack {
        Text("Widgets").font(.title2.bold())
        Spacer()
        Button("New", systemImage: "plus") { s.proposal = Tile() }
        Button("Ask agent") { s.prompt("Create a widget for ") }.disabled(s.showcase)
      }
      Text(
        "Widgets follow your selection. Thresholds highlight readings here without starting a monitor."
      ).foregroundStyle(.secondary)
      Components(s: s, shelf: s.shelf)
      if visible.isEmpty {
        Text("Start with a template").font(.headline)
        ForEach([Measure.train, .gpu, .validation, .wait, .gap], id: \.self) { m in
          Button {
            s.proposal = Tile(title: m.title, measure: m)
          } label: {
            Label(m.title, systemImage: "plus.circle").frame(
              maxWidth: .infinity, alignment: .leading)
          }.buttonStyle(.plain)
        }
      }
      ForEach(visible) { item in
        Divider()
        HStack {
          Text(item.title).font(.headline)
          Spacer()
          Button("Edit") { s.proposal = item }.buttonStyle(.link)
        }
        Text(item.measure.title + " · " + (item.thread == nil ? "All chats" : "This chat"))
          .foregroundStyle(.secondary)
        TileBody(s: s, item: item)
      }
    }
  }
}
struct Pin: View {
  @ObservedObject var s: Session
  let tile: Tile
  @AppStorage("studio.widgets.1") var saved = Data()
  var body: some View {
    let tiles = (try? JSONDecoder().decode([Tile].self, from: saved)) ?? []
    Editor(tile: tile, thread: s.thread, exists: tiles.contains { $0.id == tile.id }) { new in
      var updated = tiles.filter { $0.id != tile.id }
      if let new { updated.append(new) }
      if let data = try? JSONEncoder().encode(updated) { saved = data }
      s.proposal = nil
      s.show(3)
    }
  }
}
struct Editor: View {
  @State var tile: Tile
  let thread: String
  let exists: Bool
  let save: (Tile?) -> Void
  @Environment(\.dismiss) var dismiss
  var body: some View {
    Form {
      Text("Training widget").font(.title2.bold())
      TextField("Name", text: $tile.title)
      Picker("Metric", selection: $tile.measure) {
        ForEach(Measure.allCases, id: \.self) { Text($0.title).tag($0) }
      }
      Picker("Display", selection: $tile.style) {
        Text("Automatic").tag(String?.none)
        ForEach(["line", "bars", "area", "number"], id: \.self) {
          Text($0.capitalized).tag(Optional($0))
        }
      }
      if [Measure.train, .validation, .kl, .gap, .reward].contains(tile.measure) {
        Stepper(
          "Latest \(tile.window ?? 480) samples",
          value: Binding(get: { tile.window ?? 480 }, set: { tile.window = $0 }), in: 1...480,
          step: 1)
        Stepper(
          "Moving average · \(tile.smoothing ?? 1)",
          value: Binding(get: { tile.smoothing ?? 1 }, set: { tile.smoothing = $0 }), in: 1...50)
      }
      Toggle(
        "Highlight outside target",
        isOn: Binding(get: { tile.threshold != nil }, set: { tile.threshold = $0 ? 0 : nil }))
      if tile.threshold != nil {
        Picker("Highlight", selection: $tile.below) {
          Text("Above").tag(false)
          Text("Below").tag(true)
        }
        TextField("Threshold", value: $tile.threshold, format: .number)
      }
      Toggle(
        "Only in this conversation",
        isOn: Binding(get: { tile.thread != nil }, set: { tile.thread = $0 ? thread : nil }))
      HStack {
        if exists { Button("Remove", role: .destructive) { save(nil) } }
        Spacer()
        Button("Cancel") { dismiss() }.keyboardShortcut(.cancelAction)
        Button("Save") {
          if tile.title.isEmpty { tile.title = tile.measure.title }
          save(tile)
        }.keyboardShortcut(.defaultAction)
      }
    }.padding(24).frame(width: 415)
  }
}
