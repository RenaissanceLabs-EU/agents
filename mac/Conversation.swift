import SwiftUI

struct Conversation: View {
  @ObservedObject var s: Session
  @FocusState var focus: Bool
  @State var review = false
  var body: some View {
    VStack(spacing: 0) {
      if s.messages.isEmpty {
        VStack(alignment: .leading, spacing: 18) {
          Image(nsImage: NSApp.applicationIconImage).resizable().frame(width: 56, height: 56)
          Text("What should we explore?").font(.system(size: 27, weight: .semibold)).tracking(-0.7)
          if !s.run.isEmpty {
            Label(s.run.str("name"), systemImage: "waveform.path.ecg").foregroundStyle(.secondary)
              .lineLimit(1)
          }
          VStack(alignment: .leading, spacing: 4) {
            Suggestion("rectangle.3.group", "Build a live widget") {
              s.prompt(
                "Build an interactive widget to compare checkpoint intervals, GPU hours and estimated training costs."
              )
            }
            Suggestion("chart.xyaxis.line", "Check training progress") {
              s.capture()
              s.prompt("Review the attached measurements. What should I check next?")
            }
            Suggestion("arrow.triangle.branch", "Compare checkpoints") {
              s.prompt("How should I choose a checkpoint to promote?")
            }
          }
        }.padding(26).frame(maxWidth: 510, maxHeight: .infinity, alignment: .leading)
      } else {
        ScrollViewReader { proxy in
          ScrollView {
            LazyVStack(alignment: .leading, spacing: 22) {
              let rows = s.messages
              ForEach(Array(rows.enumerated()), id: \.offset) { i, row in
                if i == 0 || rows[i - 1].str("turn") != row.str("turn") {
                  VStack(alignment: .trailing, spacing: 6) {
                    Text(row.str("question")).textSelection(.enabled).padding(.horizontal, 16)
                      .padding(.vertical, 12).background(
                        .quaternary, in: RoundedRectangle(cornerRadius: 19))
                    if row.flag("attached") {
                      Label(row.str("run"), systemImage: "paperclip").font(.caption)
                        .foregroundStyle(.secondary)
                    }
                  }.padding(.leading, 28).frame(maxWidth: .infinity, alignment: .trailing)
                }
                Reply(s: s, row: row)
              }
              Color.clear.frame(height: 1).id("end")
            }.frame(maxWidth: 730).padding(24)
          }.onChange(of: s.messages.map { $0.str("turn") + $0.str("reply") }, initial: true) {
            proxy.scrollTo("end", anchor: .bottom)
          }
        }
      }
      if s.showcase {
        Button("Open interactive demo") { Task { await s.start("Training demo") } }.padding()
      } else {
        composer
      }
    }.font(.system(size: 14))
      .onChange(of: s.promptFocus) { focus = true }
      .onChange(of: s.thread) { review = false }
  }
  var composer: some View {
    VStack(alignment: .leading, spacing: 12) {
      if let revision = s.editingComponent {
        HStack {
          Label("Revising " + revision.title, systemImage: "hammer").lineLimit(1)
          Spacer()
          Button("Cancel") { s.editingComponent = nil }
        }
        Text("The selected provider will receive this widget’s source.").font(.caption)
          .foregroundStyle(.secondary)
      }
      if let snapshot = s.snapshot {
        HStack {
          Button {
            review.toggle()
          } label: {
            Label(
              snapshot.str("name") + " · step " + snapshot.metric("step"), systemImage: "paperclip"
            ).lineLimit(1)
          }.buttonStyle(.link)
            .popover(isPresented: $review) {
              VStack(alignment: .leading) {
                Text("Included with this message").font(.headline)
                ScrollView {
                  Text(
                    String(
                      decoding: (try? JSONSerialization.data(
                        withJSONObject: snapshot, options: [.prettyPrinted, .sortedKeys]))
                        ?? Data(), as: UTF8.self)
                  ).font(.system(.caption, design: .monospaced)).textSelection(.enabled).frame(
                    maxWidth: .infinity, alignment: .leading)
                }
              }.padding().frame(width: 335, height: 320)
            }
          Spacer()
          Button {
            s.snapshot = nil
          } label: {
            Image(systemName: "xmark.circle.fill")
          }.buttonStyle(.plain)
        }
      }
      TextField("Ask about training or create a widget…", text: $s.draft, axis: .vertical).focused(
        $focus
      ).lineLimit(2...8).textFieldStyle(.plain).onSubmit { s.send() }
      HStack(spacing: 12) {
        Menu {
          Button("Attach run snapshot") { s.capture() }.disabled(s.run.isEmpty)
          Button("Create widget") { s.prompt("Create a widget for ") }
          Button("Open metrics file…") { s.chooseFile(false) }
        } label: {
          Image(systemName: "plus.circle").font(.title3)
        }.menuStyle(.borderlessButton).menuIndicator(.hidden).fixedSize().help(
          "Add context or create a widget")
        Menu {
          ForEach(
            Array(Set((s.state["providers"] as? [String] ?? []) + ["codex", "google"])).sorted(),
            id: \.self
          ) { name in
            Button(display(name)) { s.provider = name }
          }
          Divider()
          Button("Codex + Antigravity") { s.provider = "codex,google" }
        } label: {
          Label(display(s.provider), systemImage: "sparkles")
        }.menuStyle(.borderlessButton).fixedSize()
        Spacer()
        if s.busy { ProgressView().controlSize(.small) }
        Button {
          s.send()
        } label: {
          Image(systemName: "arrow.up.circle.fill").font(.system(size: 29)).foregroundStyle(
            s.draft.isEmpty || s.busy ? Color.secondary.opacity(0.35) : Color.primary)
        }.buttonStyle(.plain).disabled(s.busy || s.draft.isEmpty).keyboardShortcut(
          .return, modifiers: .command
        ).help("Send message")
      }
    }.padding(16).background(.background, in: RoundedRectangle(cornerRadius: 20)).overlay(
      RoundedRectangle(cornerRadius: 20).stroke(
        focus ? accent.opacity(0.55) : Color.secondary.opacity(0.22))
    ).shadow(color: .black.opacity(0.055), radius: 10, y: 3)
      .frame(maxWidth: 770).padding(.horizontal, 18).padding(.bottom, 8)
      .safeAreaInset(edge: .bottom) {
        Text(
          s.provider.contains(",")
            ? "Sends this message and recent chat to both providers"
            : "Run data is shared only when attached"
        ).font(.caption).foregroundStyle(.secondary).padding(.bottom, 9)
      }
  }
}
struct Suggestion: View {
  let icon: String, title: String, action: () -> Void
  @State var hover = false
  init(_ icon: String, _ title: String, _ action: @escaping () -> Void) {
    self.icon = icon
    self.title = title
    self.action = action
  }
  var body: some View {
    Button(action: action) {
      HStack {
        Image(systemName: icon).frame(width: 21).foregroundStyle(accent)
        Text(title)
        Spacer()
        Image(systemName: "arrow.up.right").opacity(hover ? 1 : 0.35)
      }.padding(10).background(
        hover ? Color.secondary.opacity(0.09) : Color.clear, in: RoundedRectangle(cornerRadius: 10)
      ).contentShape(Rectangle())
    }.buttonStyle(.plain).onHover { hover = $0 }
  }
}
struct Reply: View {
  @ObservedObject var s: Session
  let row: Row
  @State var copied = false
  var body: some View {
    let raw = s.reply(row)
    let tiles = Tile.proposals(raw)
    VStack(alignment: .leading, spacing: 10) {
      HStack {
        Label(display(row.str("provider")), systemImage: "sparkles").font(.headline)
        Spacer()
        Button {
          NSPasteboard.general.clearContents()
          NSPasteboard.general.setString(raw, forType: .string)
          copied = true
        } label: {
          Image(systemName: copied ? "checkmark" : "doc.on.doc")
        }.buttonStyle(.plain).foregroundStyle(.secondary).help("Copy response")
      }
      if let item = Component.parse(raw, author: row.str("provider")) {
        VStack(alignment: .leading, spacing: 10) {
          Label(item.title, systemImage: "rectangle.3.group").font(.title3.bold())
          Text("Interactive widget · Review source before opening").foregroundStyle(.secondary)
            .font(
              .caption)
          HStack {
            Button("Open widget", systemImage: "play.fill") { s.component = item }.buttonStyle(
              .borderedProminent)
            Button("Revise") {
              s.editingComponent = item
              s.provider = item.author
              s.prompt("Update this widget to ")
            }
          }
          DisclosureGroup("Review source") {
            Text(item.html).font(.system(.caption, design: .monospaced)).textSelection(.enabled)
          }
        }.padding(16).frame(maxWidth: .infinity, alignment: .leading).background(
          accent.opacity(0.06), in: RoundedRectangle(cornerRadius: 14))
      } else if tiles.isEmpty {
        ForEach(Array(raw.components(separatedBy: "```").enumerated()), id: \.offset) { i, part in
          if i % 2 == 1 {
            ScrollView(.horizontal) {
              Text(part).font(.system(.callout, design: .monospaced)).textSelection(.enabled)
                .padding(12)
            }.background(.quaternary, in: RoundedRectangle(cornerRadius: 10))
          } else {
            Text(
              (try? AttributedString(
                markdown: part, options: .init(interpretedSyntax: .inlineOnlyPreservingWhitespace)))
                ?? AttributedString(part)
            ).lineSpacing(5).textSelection(.enabled).fixedSize(horizontal: false, vertical: true)
          }
        }
      } else {
        Text("Live preview · " + s.run.str("name", "No run selected")).font(.caption)
          .foregroundStyle(.secondary)
        LazyVGrid(columns: [GridItem(.adaptive(minimum: 180), spacing: 10)], spacing: 10) {
          ForEach(Array(tiles.enumerated()), id: \.offset) { _, tile in
            VStack(alignment: .leading, spacing: 12) {
              HStack {
                Text(tile.title).bold()
                Spacer()
                Button {
                  s.proposal = tile
                } label: {
                  Label("Add widget", systemImage: "plus.circle.fill").labelStyle(.iconOnly)
                }.buttonStyle(.plain).foregroundStyle(accent).font(.title2).help("Add widget")
              }
              TileBody(s: s, item: tile)
            }.padding(12).overlay(RoundedRectangle(cornerRadius: 14).stroke(.quaternary))
          }
        }
        DisclosureGroup("Original reply") { Text(raw).textSelection(.enabled) }.font(.caption)
      }
      if let guides = s.response(row)["guides"] as? [String], !guides.isEmpty {
        DisclosureGroup("Field guides") { ForEach(guides, id: \.self) { Text($0) } }.font(.caption)
          .foregroundStyle(.secondary)
      }
    }
  }
}
