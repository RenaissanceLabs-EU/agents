import Charts
import SwiftUI

// A widget describes data bindings. It never contains executable code.
enum Measure: String, Codable, CaseIterable {
  case train, validation, gpu, throughput, step, hours, queue, allocation, reward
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
    }
  }
  func samples(_ run: Row, pressure: Row) -> [[Double]] {
    switch self {
    case .train, .validation, .reward:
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
  static func proposal(_ text: String) -> Tile? {
    guard let start = text.range(of: "```widget"),
      let end = text[start.upperBound...].range(of: "```"),
      let obj = try? JSONSerialization.jsonObject(
        with: Data(text[start.upperBound..<end.lowerBound].utf8)) as? Row,
      let m = Measure(rawValue: obj.str("measure"))
    else { return nil }
    return Tile(
      title: String(obj.str("title", m.title).prefix(70)), measure: m,
      threshold: obj.num("threshold"), below: obj.flag("below"))
  }
}
struct Widgets: View {
  @ObservedObject var s: Session
  @AppStorage("studio.widgets.1") var saved = Data()
  @State var editing: Tile?
  var tiles: [Tile] { (try? JSONDecoder().decode([Tile].self, from: saved)) ?? [] }
  func save(_ items: [Tile]) { if let data = try? JSONEncoder().encode(items) { saved = data } }
  var body: some View {
    VStack(alignment: .leading, spacing: 16) {
      HStack {
        Button("New widget", systemImage: "plus") { editing = Tile() }
        Spacer()
        Button("Ask agent") {
          s.draft = "Create a widget for "
        }
      }
      Text(
        "Widgets follow your selected run. Thresholds highlight readings here without enabling background monitoring."
      ).foregroundStyle(.secondary)
      ForEach(s.messages.indices, id: \.self) { i in
        if let proposal = Tile.proposal(s.reply(s.messages[i])) {
          Button("Review proposal · " + proposal.title) { editing = proposal }
        }
      }
      ForEach(tiles.filter { $0.thread == nil || $0.thread == s.thread }) { item in
        Divider()
        HStack {
          Text(item.title).font(.headline)
          Spacer()
          Button("Edit") { editing = item }.buttonStyle(.link)
        }
        Text(item.measure.title + " · " + (item.thread == nil ? "All chats" : "This chat"))
          .foregroundStyle(.secondary)
        let pressure = s.state.obj("cluster").obj("pressure")
        let data = item.measure.samples(
          s.run, pressure: pressure.isEmpty ? s.state.obj("pressure") : pressure)
        if let value = data.last?.last {
          let reading =
            item.measure == .gpu ? data.map { $0[1] }.reduce(0, +) / Double(data.count) : value
          let warning = item.threshold.map { item.below ? reading < $0 : reading > $0 } ?? false
          Text(
            reading.formatted(.number.precision(.fractionLength(0...4)))
              + (item.measure == .gpu ? " average" : "")
          ).font(.title2.bold()).foregroundStyle(warning ? Color.orange : Color.primary)
          if let t = item.threshold {
            Text(
              (warning ? "Outside target · " : "Highlight ") + (item.below ? "below " : "above ")
                + t.formatted())
          }
          if data.count > 1 {
            Chart {
              ForEach(data.indices, id: \.self) { i in
                if item.measure == .gpu {
                  BarMark(x: .value("GPU", String(i)), y: .value("Usage", data[i][1]))
                } else {
                  LineMark(x: .value("Step", data[i][0]), y: .value("Reading", data[i][1]))
                }
              }
              if let t = item.threshold { RuleMark(y: .value("Limit", t)).foregroundStyle(.orange) }
            }.chartYScale(domain: .automatic(includesZero: item.measure == .gpu)).frame(height: 125)
          }
        } else {
          Text("No samples for this selection")
        }
      }
    }.sheet(item: $editing) { item in
      Editor(tile: item, thread: s.thread, exists: tiles.contains { $0.id == item.id }) { new in
        var items = tiles.filter { $0.id != item.id }
        if let new { items.append(new) }
        save(items)
        editing = nil
      }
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
