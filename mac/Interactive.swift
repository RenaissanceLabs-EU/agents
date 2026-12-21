import SwiftUI
import WebKit

struct Component: Identifiable, Codable {
  var id = UUID()
  var title: String
  var html: String
  var thread: String?
  var author: String
  static func parse(_ reply: String, author: String) -> Component? {
    let chunks = reply.components(separatedBy: "```")
    for (i, chunk) in chunks.enumerated() where chunks.count == 1 || i % 2 == 1 {
      let html = chunk.trimmingCharacters(in: .whitespacesAndNewlines).replacingOccurrences(
        of: "^(studio-widget|html)\\s*", with: "", options: [.regularExpression, .caseInsensitive])
      guard html.utf8.count <= 24000, html.lowercased().contains("<script"),
        html.lowercased().contains("</script>")
      else { continue }
      var title = "Interactive widget"
      if let a = html.range(of: "<title>", options: .caseInsensitive),
        let b = html[a.upperBound...].range(of: "</title>", options: .caseInsensitive)
      {
        title = String(html[a.upperBound..<b.lowerBound].prefix(75))
      }
      return Component(title: title, html: html, author: author)
    }
    return nil
  }
  var storageKey: String { "studio.component.inputs." + id.uuidString }
  static func readings(_ s: Row, _ p: Row) -> Row {
    var result = Row()
    for k in ["step", "loss", "val_loss", "hours", "allocated", "tokens_per_sec"] {
      result[k] = s.num(k)
    }
    result["gpu"] = s["gpu"] as? [Double]
    for k in ["train", "val", "kl", "reward"] {
      result[k] = (s[k] as? [[Double]])?.suffix(480).map { Array($0.prefix(2)) }
    }
    var cluster = Row()
    for k in ["total", "busy", "free", "blocked"] { cluster[k] = p.num(k) }
    cluster["pending"] = p.obj("pending").num("count")
    cluster["medianWaitSeconds"] = p.obj("starts").num("median")
    result["cluster"] = cluster
    return result
  }
}

@MainActor final class ComponentShelf: ObservableObject {
  @Published var items: [Component] = [] {
    didSet {
      if let data = try? JSONEncoder().encode(items) {
        UserDefaults.standard.set(data, forKey: "studio.components.v1")
      }
    }
  }
  @Published var removed: Component?
  init() {
    if let data = UserDefaults.standard.data(forKey: "studio.components.v1"),
      let saved = try? JSONDecoder().decode([Component].self, from: data)
    {
      items = saved
    }
  }
  func pin(_ item: Component, scope: String?) {
    var copy = item
    copy.thread = scope
    items.removeAll { $0.id == item.id }
    items.insert(copy, at: 0)
  }
  func remove(_ item: Component) {
    if let previous = removed { UserDefaults.standard.removeObject(forKey: previous.storageKey) }
    removed = item
    items.removeAll { $0.id == item.id }
  }
}

// HTML runs only inside an opaque sandbox frame. The parent owns all communication.
// Never interpolate generated content or stored values into the trusted document.
struct ComponentSurface: NSViewRepresentable {
  let item: Component
  let data: Row
  @Binding var problem: String
  func makeCoordinator() -> Bridge { Bridge(item, $problem) }
  func makeNSView(context: Context) -> WKWebView { Self.make(context.coordinator) }
  @MainActor static func make(_ coordinator: Bridge) -> WKWebView {
    let config = WKWebViewConfiguration()
    config.websiteDataStore = .nonPersistent()
    config.preferences.javaScriptCanOpenWindowsAutomatically = false
    config.userContentController.add(coordinator, name: "widgetState")
    let web = WKWebView(frame: .zero, configuration: config)
    web.navigationDelegate = coordinator
    web.uiDelegate = coordinator
    web.allowsLinkPreview = false
    web.loadHTMLString(Bridge.shell, baseURL: nil)
    return web
  }
  func updateNSView(_ web: WKWebView, context: Context) { context.coordinator.refresh(web, data) }
  static func dismantleNSView(_ web: WKWebView, coordinator: Bridge) {
    coordinator.ready = false
    web.configuration.userContentController.removeScriptMessageHandler(forName: "widgetState")
    web.stopLoading()
    web.navigationDelegate = nil
    web.uiDelegate = nil
  }
  @MainActor
  final class Bridge: NSObject, WKNavigationDelegate, WKUIDelegate, WKScriptMessageHandler {
    let item: Component
    let error: Binding<String>
    var ready = false
    var latest = Row()
    var last: Data?
    init(_ item: Component, _ error: Binding<String>) {
      self.item = item
      self.error = error
    }
    func webView(
      _ webView: WKWebView, decidePolicyFor action: WKNavigationAction,
      decisionHandler: @escaping (WKNavigationActionPolicy) -> Void
    ) {
      let url = action.request.url?.absoluteString
      decisionHandler(
        action.targetFrame != nil && (url == "about:blank" || url == "about:srcdoc")
          && action.navigationType == .other ? .allow : .cancel)
    }
    func webView(
      _ webView: WKWebView, runOpenPanelWith parameters: WKOpenPanelParameters,
      initiatedByFrame frame: WKFrameInfo, completionHandler: @escaping ([URL]?) -> Void
    ) { completionHandler(nil) }
    func webView(
      _ webView: WKWebView, requestMediaCapturePermissionFor origin: WKSecurityOrigin,
      initiatedByFrame frame: WKFrameInfo, type: WKMediaCaptureType,
      decisionHandler: @escaping (WKPermissionDecision) -> Void
    ) { decisionHandler(.deny) }
    func webViewWebContentProcessDidTerminate(_ webView: WKWebView) {
      error.wrappedValue = "Widget stopped. Reload it or request a revision."
    }
    func webView(_ web: WKWebView, didFinish navigation: WKNavigation!) {
      let state = UserDefaults.standard.string(forKey: item.storageKey) ?? "{}"
      web.callAsyncJavaScript(
        "mount(source,JSON.parse(saved),metrics)",
        arguments: ["source": item.html, "saved": state, "metrics": latest], in: nil, in: .page
      ) { [weak self] result in
        if case .failure(let e) = result {
          self?.error.wrappedValue = e.localizedDescription
        } else {
          self?.ready = true
        }
      }
    }
    func refresh(_ web: WKWebView, _ data: Row) {
      latest = data
      guard ready,
        let stamp = try? JSONSerialization.data(withJSONObject: data, options: .sortedKeys),
        last != stamp
      else { return }
      last = stamp
      web.callAsyncJavaScript(
        "publish(metrics)", arguments: ["metrics": data], in: nil, in: .page, completionHandler: nil
      )
    }
    func userContentController(
      _ controller: WKUserContentController, didReceive message: WKScriptMessage
    ) {
      guard message.frameInfo.isMainFrame, let row = message.body as? Row else { return }
      if let text = row["error"] as? String { error.wrappedValue = String(text.prefix(220)) }
      if let text = row["save"] as? String, text.utf8.count < 16384,
        (try? JSONSerialization.jsonObject(with: Data(text.utf8))) is Row
      {
        UserDefaults.standard.set(text, forKey: item.storageKey)
      }
    }
    static let shell = #"""
      <!doctype html><meta http-equiv="Content-Security-Policy" content="default-src 'none'; script-src 'unsafe-inline'; style-src 'unsafe-inline'; img-src data:; frame-src about:; connect-src 'none'; form-action 'none'; base-uri 'none'; object-src 'none'; worker-src 'none'">
      <meta name="referrer" content="no-referrer">
      <style>html,body,iframe{border:0;width:100%;height:100%;margin:0;display:block;color-scheme:light dark}</style>
      <iframe sandbox="allow-scripts" allow="camera 'none'; microphone 'none'; geolocation 'none'; clipboard-read 'none'; clipboard-write 'none'"></iframe>
      <script>
      const frame=document.querySelector('iframe');
      let current={},timer;
      function publish(data){current=data;frame.contentWindow.postMessage({update:data},'*')}
      addEventListener('message',e=>{
        if(e.source!==frame.contentWindow || !e.data)return;
        const msg=e.data;
        if(msg.ready)publish(current);
        if(typeof msg.error==='string')webkit.messageHandlers.widgetState.postMessage({error:msg.error.slice(0,220)});
        if(typeof msg.save==='string' && msg.save.length<16384){
          clearTimeout(timer);
          timer=setTimeout(()=>webkit.messageHandlers.widgetState.postMessage({save:msg.save}),80);
        }
      });
      function mount(source,saved,data){
       current=data;
       const safe=obj=>JSON.stringify(obj).replaceAll('<','\\u003c');
       const start='<!doctype html><meta charset="utf-8"><style>:root{color-scheme:light dark;font:14px system-ui}*{box-sizing:border-box}body{margin:0;padding:14px;overflow-wrap:anywhere}input,button,select{font:inherit}</style><script>'+
        'window.studio={data:'+safe(data)+',state:'+safe(saved)+',save(value){this.state=value;parent.postMessage({save:JSON.stringify(value)},"*")}};'+
        'addEventListener("message",e=>{if(e.source===parent&&e.data.update){studio.data=e.data.update;window.onStudioData?.(studio.data)}});'+
        'addEventListener("error",e=>parent.postMessage({error:String(e.message)},"*"));'+
        'addEventListener("load",()=>parent.postMessage({ready:true},"*"));<\/script>';
       frame.srcdoc=start+source;
      }
      </script>
      """#
  }
}

struct ComponentPanel: View {
  @ObservedObject var s: Session
  @ObservedObject var shelf: ComponentShelf
  let item: Component
  @State private var problem = ""
  @State private var revision = UUID()
  @State private var source = false
  @State private var live = false
  @Environment(\.dismiss) var dismiss
  var body: some View {
    VStack(alignment: .leading, spacing: 12) {
      HStack {
        VStack(alignment: .leading) {
          Text(item.title).font(.title2.bold())
          Text(display(item.author) + " · Interactive widget").foregroundStyle(.secondary)
        }
        Spacer()
        Button(
          source ? "Preview" : "Source",
          systemImage: source ? "play" : "chevron.left.forwardslash.chevron.right"
        ) { source.toggle() }
        Button("Done") { dismiss() }.keyboardShortcut(.cancelAction)
      }
      Divider()
      if source {
        ScrollView([.vertical, .horizontal]) {
          Text(item.html).font(.system(.body, design: .monospaced)).textSelection(.enabled)
            .padding()
        }.frame(maxWidth: .infinity, maxHeight: .infinity)
      } else {
        ComponentSurface(
          item: item, data: live ? Component.readings(s.run, s.pressure) : [:], problem: $problem
        ).id(revision)
        if !problem.isEmpty { Text(problem).foregroundStyle(.orange).lineLimit(3) }
      }
      Divider()
      HStack {
        Toggle("Share numeric run and cluster metrics with widget", isOn: $live).toggleStyle(
          .switch
        ).controlSize(.small)
        Spacer()
        Button("Reload", systemImage: "arrow.clockwise") {
          revision = UUID()
          problem = ""
        }
        Button("Reset inputs") {
          UserDefaults.standard.removeObject(forKey: item.storageKey)
          revision = UUID()
          problem = ""
        }
      }
      HStack {
        Button("Ask for changes", systemImage: "sparkles") {
          s.editingComponent = item
          s.provider = item.author
          s.prompt("Update this widget to ")
          dismiss()
        }.disabled(s.showcase)
        Spacer()
        if shelf.items.contains(where: { $0.id == item.id }) {
          Button("Remove", role: .destructive) {
            shelf.remove(item)
            dismiss()
          }
        } else {
          Button("Pin to this chat") {
            shelf.pin(item, scope: s.thread)
            s.show(3)
            dismiss()
          }
          Button("Pin to all chats") {
            shelf.pin(item, scope: nil)
            s.show(3)
            dismiss()
          }.buttonStyle(.borderedProminent)
        }
      }
    }.padding(20).frame(minWidth: 660, idealWidth: 780, minHeight: 520, idealHeight: 640)
      .onChange(of: live) { if !live { revision = UUID() } }
  }
}

struct Components: View {
  @ObservedObject var s: Session
  @ObservedObject var shelf: ComponentShelf
  @State var selected: UUID?
  @State private var problem = ""
  @State private var liveID: UUID?
  var body: some View {
    let items = shelf.items.filter { $0.thread == nil || $0.thread == s.thread }
    if let removed = shelf.removed {
      Button("Undo removal · " + removed.title) {
        shelf.pin(removed, scope: removed.thread)
        shelf.removed = nil
      }
    }
    if let item = items.first(where: { $0.id == selected }) ?? items.first {
      VStack(alignment: .leading, spacing: 10) {
        HStack {
          Menu {
            ForEach(items) { entry in
              Button(entry.title) {
                selected = entry.id
                liveID = nil
                problem = ""
              }
            }
          } label: {
            Text(item.title).font(.headline)
          }.menuStyle(.borderlessButton)
          Spacer()
          Button {
            s.component = item
          } label: {
            Image(systemName: "arrow.up.left.and.arrow.down.right")
          }.help("Expand or edit")
        }
        if s.component == nil {
          ComponentSurface(
            item: item, data: liveID == item.id ? Component.readings(s.run, s.pressure) : [:],
            problem: $problem
          ).id(item.id.uuidString + String(liveID == item.id)).frame(height: 410).clipShape(
            RoundedRectangle(cornerRadius: 10))
        }
        if !problem.isEmpty { Text(problem).foregroundStyle(.orange) }
        Toggle(
          "Read numeric metrics",
          isOn: Binding(get: { liveID == item.id }, set: { liveID = $0 ? item.id : nil })
        ).toggleStyle(.switch).controlSize(.small)
        Text(item.thread == nil ? "All chats" : "This chat").font(.caption).foregroundStyle(
          .secondary)
        Divider()
      }.onChange(of: item.id) {
        liveID = nil
        problem = ""
      }
    }
  }
}
