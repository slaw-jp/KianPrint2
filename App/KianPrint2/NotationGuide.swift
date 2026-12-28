import AppKit
import SwiftUI
import KianPrintCore

@MainActor
final class GuideWindow {
    static let shared = GuideWindow()
    private let panel = NSPanel(contentRect: NSRect(x: 0, y: 0, width: 760, height: 620),
                                styleMask: [.titled, .closable, .resizable], backing: .buffered, defer: false)
    private let state = GuideState()

    private init() {
        panel.title = "記法早見表"
        panel.isReleasedWhenClosed = false
        panel.hidesOnDeactivate = false
        panel.level = .normal
        panel.contentView = NSHostingView(rootView: NotationGuide(state: state) { [weak self] pinned in
            self?.panel.level = pinned ? .floating : .normal
        })
        panel.center()
        panel.setFrameAutosaveName("NotationGuide")
    }

    func show(samples: Bool = false) {
        if samples || state.samples {
            state.samples = samples
            state.query = ""
            state.selection = state.matches.first?.title
        }
        panel.makeKeyAndOrderFront(nil)
    }
}

private struct Example {
    let section: String
    let title: String
    let note: String
    let source: String
    let preview: String

    init(_ section: String, _ title: String, _ note: String, _ source: String, preview: String? = nil) {
        self.section = section
        self.title = title
        self.note = note
        self.source = source
        self.preview = preview ?? source
    }

    static let sections = ["文字・段落", "表・タブ配置", "用紙・書式", "番号・字下げ", "サンプル原稿"]
    static let catalog: [Example] = {
        let text = sections[0], table = sections[1], paper = sections[2], number = sections[3]
        let cells = "セルはTabで区切ります。Lは左、Cは中央、Rは右。左揃えのLは省略できます。"
        var items: [Example] = [
            Example(text, "右揃え", "右寄せにする行の末尾に付けます。", "以上@right"),
            Example(text, "右端に余白", "右寄せの位置を右端から36pt内側にします。", "原告訴訟代理人弁護士　架　空　太　郎@right(36)"),
            Example(text, "中央揃え", "中央寄せにする行の末尾に付けます。", "記@center"),
            Example(text, "文字サイズ", "その行の文字の大きさをポイントで指定します。", "附属書類@size(18)"),
            Example(text, "中央揃えとサイズ", "表題の配置と文字サイズを併用できます。", "訴　　状@center@size(18)"),
            Example(text, "太字", "強調する部分をアスタリスク2個ずつで囲みます。", "代金は**１００万円**とする。"),
            Example(text, "斜体", "斜体にする部分をアスタリスクで囲みます。", "資料 *Annex A*"),
            Example(text, "改ページ", "独立した行に書きます。次の行から新しいページです。", "@page",
                    preview: "本文の末尾\n@page\n別紙@center"),
            Example(table, "罫線付きの表", cells + " 先頭行は中央揃えの見出しで、改ページ後に繰り返します。列幅の単位は本文の文字サイズです。",
                    "@table(6C, 16, 10R)\n番号\t品名\t金額\n１\t商品Ａ\t10,000\n@end"),
            Example(table, "証拠説明書の表", cells + " 空欄にはTabを続けて入力します。",
                    "@table(4C, 8, 3C, 6C, 6, 10)\n符号番号\t標目\t\t作成年月日\t作成者\t立証趣旨\n甲１\t契約書\t原本\tR8.4.1\t原告\t契約の成立\n@end"),
            Example(table, "見出しなしの表", "noheader で1行目から本文の配置になります。",
                    "@table(12, 12R; noheader)\n代金\t１００万円\n送料\t１万円\n@end"),
            Example(table, "罫線なし・金額", "訴額や印紙額をタブで揃えます。既定では見出しなしです。",
                    "@tab(10, 12R)\n訴訟物の価額\t１０００万円\n貼用印紙額\t１００万円\n@end"),
            Example(table, "罫線なし・見出し", "header で改ページ後にも見出しを表示します。",
                    "@tab(12, 12R; header)\n項目\t金額\n代金\t１００万円\n@end"),
            Example(table, "途中で配置変更", "次の行から有効です。@align(C) のように1文字なら全列に適用します。",
                    "@table(12, 6R, 8R)\n品名\t数量\t金額\n商品Ａ\t２\t10,000\n@align(C,C,R)\n合計\t２\t10,000\n@end"),
            Example(table, "表の終了", "表・タブ配置の最後に独立した行で書きます。", "@end",
                    preview: "@tab(8, 10R)\n代金\t１００万円\n@end\n以上@right"),
            Example(paper, "裁判所プリセット", "文頭に置きます。設定を省略しても同じ37字×26行です。他の設定は無視されます。",
                    "---\npreset: court\n---", preview: "---\npreset: court\n---\n準備書面@center"),
            Example(paper, "余白・フォント・行間", "文頭の設定例です。A4のみ。文字間隔はkern、行間はspacing、ページ番号はon/off。手動設定では37字×26行は保証されません。",
                    "---\npaper: A4\nfont: Hiragino Mincho ProN W3\nfont-size: 12pt\ntop: 25mm\nbottom: 25mm\nleft: 30mm\nright: 22mm\nkern: 0pt\nspacing: 6pt\npage-number: off\nkinsoku: court\n---"),
            Example(number, "番号とインデント", "ナンバリングは行頭から。外側は全角、括弧と括弧内の数字は半角です。",
                    "第１　請求の原因\n１　契約の成立\n(1)　申込み\nア　日時\n(ア)　年月日\nａ　補足\n(a)　詳細"),
            Example(number, "条文・複合番号", "番号を組み合わせると階層に応じて字下げします。",
                    "第１条　目的\n１(1)　項目\n(1)ア　内訳\nア(ア)　詳細\n(ア)ａ　補足\nａ(a)　備考"),
            Example(number, "継続段落・丸数字", "全角空白2字で字下げを引き継ぎます。①〜⑳は直前より1段深くなります。",
                    "１　契約の成立\n　　当事者は次のとおり合意した。\n①　代金\n②　支払期日")
        ]
        for name in ["訴状", "答弁書", "準備書面", "証拠説明書", "手紙"] {
            if let url = Bundle.main.url(forResource: name, withExtension: "txt", subdirectory: "Samples"),
               let source = try? String(contentsOf: url, encoding: .utf8) {
                items.append(Example(sections[4], name, "原稿全体をコピーしてテキストエディタに貼り付けられます。", source))
            }
        }
        return items
    }()
}

private final class GuideState: ObservableObject {
    @Published var query = ""
    @Published var samples = false
    @Published var selection: String? = Example.catalog.first?.title

    var matches: [Example] {
        Example.catalog.filter { item in
            (!samples || item.section == Example.sections.last) &&
            query.split(whereSeparator: \.isWhitespace).allSatisfy {
                [item.title, item.section, item.note, item.source].joined(separator: " ").localizedStandardContains(String($0))
            }
        }
    }
}

private struct NotationGuide: View {
    @ObservedObject var state: GuideState
    let setLevel: (Bool) -> Void
    @State private var pinned = false

    var body: some View {
        let matches = state.matches
        VStack(spacing: 0) {
            HStack {
                TextField("目的や記法で検索（右寄せ、金額、@tab）", text: $state.query)
                    .textFieldStyle(.roundedBorder)
                if !state.query.isEmpty {
                    Button("クリア") { state.query = "" }
                }
                Toggle("常に手前に表示", isOn: $pinned)
                    .onChange(of: pinned, perform: setLevel)
            }.padding(12)
            Divider()
            HSplitView {
                VStack(spacing: 0) {
                    Picker("種類", selection: $state.samples) {
                        Text("すべて").tag(false)
                        Text("サンプル").tag(true)
                    }.labelsHidden().pickerStyle(.segmented).padding(8)
                    List(selection: $state.selection) {
                        ForEach(Example.sections, id: \.self) { section in
                            let rows = matches.filter { $0.section == section }
                            if !rows.isEmpty {
                                Section(section) {
                                    ForEach(rows, id: \.title) { item in
                                        Text(item.title).tag(item.title)
                                    }
                                }
                            }
                        }
                    }.listStyle(.sidebar)
                }.frame(minWidth: 168, idealWidth: 192, maxWidth: 260)
                Group {
                    if let item = matches.first(where: { $0.title == state.selection }) ?? matches.first {
                        ExampleDetail(item: item).id(item.title)
                    } else {
                        Text("該当する項目がありません").foregroundStyle(.secondary)
                    }
                }.frame(minWidth: 350, maxWidth: .infinity, maxHeight: .infinity)
            }
        }
        .frame(minWidth: 540, minHeight: 400)
        .onChange(of: matches.map(\.title)) { titles in
            if !titles.contains(state.selection ?? "") { state.selection = titles.first }
        }
    }
}

private struct ExampleDetail: View {
    let item: Example
    @State private var copied = false
    @State private var pages: [KianPage] = []
    @State private var error: String?

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text(item.title).font(.title2.bold())
                Spacer()
                Button {
                    let board = NSPasteboard.general
                    board.clearContents()
                    copied = board.setString(item.source, forType: .string)
                } label: {
                    Label(copied ? "コピー済み" : "コピー", systemImage: copied ? "checkmark" : "doc.on.doc")
                }.buttonStyle(.borderedProminent)
            }
            Text(item.note).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
            ScrollView([.horizontal, .vertical]) {
                Text(verbatim: item.source).font(.system(.body, design: .monospaced))
                    .textSelection(.enabled).padding(10)
            }
            .frame(maxWidth: .infinity, idealHeight: 115, maxHeight: 160, alignment: .topLeading)
            .background(Color(nsColor: .textBackgroundColor), in: RoundedRectangle(cornerRadius: 6))
            Text("組版例").font(.headline)
            if let error { Text(error).foregroundStyle(.red) }
            GeometryReader { bounds in
                ScrollView {
                    VStack(spacing: 12) {
                        ForEach(pages.indices, id: \.self) { index in
                            let page = pages[index]
                            let scale = max(1, bounds.size.width - 24) / page.size.width
                            PageRepresentable(page: page, zoom: scale)
                                .frame(width: page.size.width * scale, height: page.size.height * scale)
                                .shadow(radius: 1)
                        }
                    }.padding(.vertical, 10).frame(maxWidth: .infinity)
                }.background(Color(nsColor: .underPageBackgroundColor))
            }
        }
        .padding(16)
        .onAppear {
            do {
                let source = item.section == Example.sections[2] && item.preview == item.source
                    ? item.source + "\n書式設定の例@center\n本文の文字サイズと余白を確認します。" : item.preview
                pages = KianLayoutEngine().layout(try KianParser().parse(source)).pages
            } catch { self.error = error.localizedDescription }
        }
    }
}
