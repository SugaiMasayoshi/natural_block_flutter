# natural_block_flutter

[English](README.md)

普通の文章をそのまま通す軽量マークアップ言語
[natural_block](https://github.com/SugaiMasayoshi/natural_block) を描く、Flutter
のウィジェットです。ブロック、横並び、表、寄せ、伸びる余白、意味に基づく装飾、
コードが、`Column`、`Row`、`Table`、`Spacer`、選択できる `Text.rich` になり、
周りの文字の色に合わせて描かれます。

構文は
[natural_block の README](https://github.com/SugaiMasayoshi/natural_block/blob/main/README.ja.md)
を見てください。

## 見え方

このソースは

````text
:++*%natural_block:: sample

Ordinary prose passes through. C++, 100%, Really?! and you@example.com are untouched.

:!Danger:! and :%Success:% and :*Emphasis:*

Alignment starts a line with `<` `=` `>`; a row starts a line with `^` and closes with `^`.

```
final x = a == b ? 1 : 2;
cat file.txt | grep foo | wc -l
```

A table is wrapped in `~`. Columns fit their content.

~
:*Item::^>:*Price::^=:*Stock::^
Apple^150^12^
Banana^98^3^
Grape^1280^1^
~

:-A region on its own lines becomes a box; one inside a line becomes monospace text.

^Updated^^>2026-09-02^
````

次のように描かれます。

![上のソースを NaturalBlockView で描いたもの](doc/showcase.png)

## はじめに

```
flutter pub add natural_block_flutter
```

`natural_block` を再エクスポートしているので、1つの import でノードの型や
`SpanDecoration` も使えます。

## 使い方

```dart
import 'package:material_ui/material_ui.dart';
import 'package:natural_block_flutter/material.dart';
import 'package:natural_block_flutter/natural_block_flutter.dart';

class Example extends StatelessWidget {
  const Example({super.key});

  @override
  Widget build(BuildContext context) {
    return NaturalBlockView(
      source: '=:++*見出し\n:!在庫切れ:! です\n^<品名^>価格^',
      theme: const NaturalBlockTheme().resolve(Theme.of(context).colorScheme),
    );
  }
}
```

`NaturalBlockView` が受け取るもの：

- `source`：描くマークアップ。
- `theme`：`NaturalBlockTheme`。下の「テーマ」を参照。
- `builders`：ノードの種類ごとに、描くウィジェットを差し替える
  `NaturalBlockBuilders`。
- `customRuns`：文中のカスタム（`` @`...` ``）のハンドラ。既定は空なので、文中の
  カスタムは見た目が付くだけで、何も起きません。
- `customBlocks`：ブロックのカスタム（`` @``` ``）のハンドラ。下の「カスタムの
  ブロック」を参照。

`customRuns`、`customBlocks`、`builders` は `const` でなければなりません。そうで
ないとアナライザが警告します。ハンドラとビルダはトップレベルの関数として書いて
ください。

ブロックやセルをまたいで文字を選択できるようにするには、ビューを
`SelectionArea` で包みます。

先に木を読んで設定を拾うときなど、解析済みの `DocumentNode` を描くには
`NaturalBlockView.document(document: document)` を使います。`source` の代わりに
`document` を受け取り、それ以外は同じです。

## テーマ

```dart
NaturalBlockView(
  source: source,
  theme: const NaturalBlockTheme(
    base: TextStyle(fontSize: 20),
    striped: true,
  ),
);
```

テーマは、変えたいものだけを書きます。`striped: true` にすると、表の行を罫線では
なく縞で分けます。

テーマが決めていない色は、ビューが文字色から決めるので、ダークモードにも合います。
`:!` は赤、`:%` は緑で、文字色に合わせた明るさにします。罫線、縞、コードの背景は
文字色を薄くして描きます。`fillColors(negative:, positive:, rule:, stripe:,
rawBackground:)` で色を決めておくこともできます。カスタムは下線で示します。

Material のアプリでは、`package:natural_block_flutter/material.dart` の
`resolve(scheme)` で `ColorScheme` から色を決めます。`:!` はエラーの色、`:%` は
明るさに合わせた緑、カスタムは主の色になり、罫線、縞、コードの背景も配色の色に
なります。トーンとカスタムのスタイルは、その色の上に重ねるので、色を書かなければ
配色の色のままです。

| フィールド | 決めるもの |
|---|---|
| `base`、`negative`、`positive`、`emphasis`、`custom` | 装飾ごとの文字のスタイル |
| `fontScale` | `:+` / `:-` の段ごとに、周りの文字の何倍で描くか。既定は `FontScale.steps(1.2)` で1段 1.2 倍。`min:` と `max:` で倍率の下限と上限を決められる |
| `tableCellPadding`、`tableBorder`、`striped`、`tableStripe` | 表 |
| `raw`、`rawPadding`、`rawDecoration`、`rawScrollsHorizontally` | コードの区間 |

`styleFor(decoration, baseSize: ..., kind: ...)` は、区間を描くときのスタイルを返します。
`kind` には区間の種類の見た目を渡します。カスタムの区間なら `custom` です。
`base` に `height` を書くと、行の上下に足される余白は、`:+` や `:-` で大きさを
変えても同じピクセル数のままです。大きな行だけ間が広がることはありません。
`rawDecoration` の色は、文中のコードの背景にも使います。
既定の `raw` のフォントは日本語を持たないので、コードの中の日本語は別のフォントで
描かれ、その背景が隣の英字より高くなります。日本語を含むなら、BIZ UDGothic のように
両方を持つ等幅のフォントを `raw` に指定してください。
罫線や枠を消すには、`const TableBorder()` や `const BoxDecoration()` を渡します。

## 文中のカスタム

`` @`...` `` の中身が何を意味するかは、ハンドラが決めます。各カスタムは
`customRuns` のハンドラに順に渡され、ハンドラは `null` を返して見送れます。

### タップできる文字

```dart
RunRendering? links(CustomRun run) {
  if (!run.text.startsWith('https://')) return null;
  return tappableText(
    run,
    onTap: (context) {
      // 例：url_launcher で launchUrl(Uri.parse(run.text))。
    },
  );
}

NaturalBlockView(source: source, customRuns: const [links]);
```

`onTap` は、タップした時点のその行の `BuildContext` を受け取ります。

### 自分で作る span

ハンドラは、行に入れる span と、その span が持つものを解放する `dispose` を
返します。

```dart
RunRendering? mentions(CustomRun run) {
  if (!run.text.startsWith('@')) return null;

  final recognizer = TapGestureRecognizer()
    ..onTap = () => run.withContext((context) => openProfile(context, run.text));
  return (
    span: TextSpan(text: run.text, style: run.style, recognizer: recognizer),
    dispose: recognizer.dispose,
  );
}
```

- `dispose` は必須です。作った recognizer はすべてここで解放し、解放するものが
  なければ `() {}` を渡します。
- `widgetRun(child)` は、行の中にウィジェットを、文字の高さの中央に揃えて
  描きます。child には有限の高さを与えてください。
- `run.style` は、その区間が本来描かれるはずだったスタイルです。
  `run.decoration` は、ソースにその区間について書かれていたことです。
- `run.withContext` は、タップのような後の時点で、その行の `BuildContext` を
  渡します。描いている最中に呼ぶと assert で止まります。

### 画像

画像は、中身が `image(<url>)` の文中のカスタムとして書きます。

```dart
NaturalBlockView(
  source: '@`image(https://example.com/a.png)`',
  customRuns: const [NaturalBlockImages.network],
);
```

- `NaturalBlockImages.network` は、ネットワークの URL を描きます。入れるまでは
  無効です。外部の画像を描くと、文書が開かれたことが第三者に伝わるからです。
- `NaturalBlockImages.local` は、手元のファイルを描きます。Web では見送ります。
  読み手のマシンのファイルを指してよいと信頼できる文書にだけ入れてください。
- Windows のパスはスラッシュで書きます：`image(C:/Users/you/a.png)`
- 相対パスは、どちらも見送ります。解決するには、自分のハンドラを前に置きます。

  ```dart
  RunRendering? assets(CustomRun run) {
    final source = NaturalBlockImages.sourceOf(run.text);
    if (source == null ||
        NaturalBlockImages.kindOf(source) != ImageSourceKind.relative) {
      return null;
    }
    return widgetRun(Image.asset(source));
  }
  ```

  文書のフォルダなどからアプリが解決したファイルを読むには、`path` に渡します。
  `NaturalBlockImages.localImage(run.text, run.style, path: resolved)` は書いた
  大きさに従い、
  ファイルがないときは書いたとおりの中身を出します。

  文書の外、たとえばページの背景に画像を置くには、
  `NaturalBlockImages.imageOf(source, fit: BoxFit.cover)` を使います。URL か
  ファイルのパスを `fit` のとおりに描き、相対パスや、Web でのファイルには null を
  返します。

- 画像は元の大きさで、置いた場所が狭ければそれに収まる大きさで描かれます。
  大きさは `width:` と `height:` で、論理ピクセルか、置いた場所いっぱいの
  `fill` で書きます。

  ```text
  @`image(photos/a.png, width: 800)`
  @`image(photos/a.png, height: fill)`
  @`image("https://example.com/a,b.png", width: 400, height: 300)`
  ```

  片方だけなら、もう片方は画像の縦横比で決まります。両方なら、その中に
  縦横比を保って収まります。どちらでも、置いた場所より大きくはなりません。
  周りの装飾（`:+` / `:-`）は画像の大きさを変えません。
- ブロックのカスタムでも、中身を `image(...)` にすれば描けます。
  `customBlocks` に `NaturalBlockImages.networkBlock` か `localBlock` を
  入れます。中に行を書いたブロックは、その行が読めるよう見送ります。
  読めない中身のブロックを見送ると、行がないので何も描かれません。
- 場所が2つある、`width` と `height` 以外の名前がある、大きさが正の数でも
  `fill` でもない、といった読めない中身は描かずに見送ります。書いたとおりの
  文字が出るので、`widht: 800` のような書き間違いに気づけます。

### 中身の慣習

決まりではなく、慣習です。

| 文字 | 意味 |
|---|---|
| `https://...` | 外部の URL |
| `#name` | 同じ文書の中の行き先 |
| `path#name` | 別の文書の中の行き先 |
| `@name` | メンション |
| `image(<url>)` | 画像 |

中身は人が読める形にしておいてください。それを知らないアプリでも、文字として
表示されます。

引数を取る中身を自分で作るときは、`image(...)` と同じ形にします。
`payloadArgument(run.text, 'note')` は `note(...)` の括弧の中を返し、そうでない
中身なら null を返します。ハンドラの中でも、木から拾った文字にも使えます。
複数の値は、カンマで区切って `readArguments` で読みます。`name: value` と
書いた値は名前付きになります。読めない引数や知らない名前があれば、描かずに
見送ると、書いた人に書いたとおりの文字が見えます。

## カスタムのブロック

行頭の `` @``` `` で書くブロックのカスタム（`CustomNode`）は、`customBlocks` の
ハンドラに `CustomBlock` として順に渡され、最初にウィジェットを返したものが
描きます。フェンスの行の後ろが `payload`、次の行からが `text` です。どれも描かな
ければ `text` を raw のブロックとして描き、`text` が空なら何も描きません。知らない
カスタムでも、書いた文字は読めます。

```dart
Widget? notes(CustomBlock block) => switch (payloadParts(block.payload)) {
  (name: 'note', argument: _) => const SizedBox.shrink(),
  _ => null,
};

NaturalBlockView(source: source, customBlocks: const [notes]);
```

- `block.style` は、そのブロックの装飾を付けたカスタムの区間の文字のスタイルで、
  大きさは決まっています。中身を文字で出すときに使います。
- ブロックのハンドラはウィジェットを返すので、文中のハンドラのように後で解放する
  ものはありません。
- どれも描かなかったときの見た目は `unclaimedBlock(block)` で得られます。

## ビルダ

`NaturalBlockBuilders` は、ノードの種類ごとに1つのビルダを持ちます：`row`、
`cell`、`column`、`table`、`tableCell`、`text`、`raw`、`custom`、`spacer`。
それぞれの既定は、その種類をいつもどおりに描くものなので、変えるものだけを
指定します。既定の `spacer`
は、余った高さを分け合う `SpacerNodeView` です。`child` で、その高さの中に何か
を描けます。決まった高さの空白などに差し替えることもできます。

```dart
Widget spacedText(TextNode node, NaturalBlockScope scope) => Padding(
  padding: const EdgeInsets.only(bottom: 8),
  child: buildTextNode(node, scope),
);

const builders = NaturalBlockBuilders(text: spacedText);
```

- 既定のビルダとそのウィジェットは、処理を任せたり再利用したりできるよう公開して
  います。
  - ビルダ: `buildRowNode`、`buildCellNode`、`buildColumnNode`、
    `buildTableNode`、`buildTableCellNode`、`buildTextNode`、`buildRawNode`、
    `buildCustomNode`、`buildSpacerNode`
  - ウィジェット: `RowNodeView`、`ColumnNodeView`、`TableNodeView`、
    `TextNodeView`、`RawNodeView`、`CustomNodeView`、`SpacerNodeView`
- `SpacerNodeView` は、縦の並びの高さに上限があることを `SpacerRoom` から知った
  ときだけ、余りの高さを取ります。自前の縦の並びで伸びる余白を使うときは、
  `SpacerRoom` で知らせてください。
- 子へは `buildLayouts(node.children, scope)` か
  `buildContents(node.children, scope)` で再帰してください。同じテーマ、
  ビルダ、ハンドラが引き継がれます。
- ビルダは `BuildContext` を受け取りません。InheritedWidget を読むには
  `Builder` を返してください。それが変わったとき、Flutter はその部分だけを
  描き直します。

## 描いた文字から書いたものを知る

文中の区間とコードのブロックは、それぞれのノードを持つ `NodeSpan` で描きます。
ハンドラが返した span も、その区間の `NodeSpan` の中に入ります。
`NodeSpan.at(paragraph.text, offset)` で、`RenderParagraph` の文字の位置から
ノードを引けるので、描いた結果を読むとき、装飾をスタイルから推し量らずに、
書かれたとおりに取れます。

```dart
final node = NodeSpan.at(paragraph.text, offset)?.node;
if (node is InlineNode) print(node.decoration);
```

## 制限

- `|` だけの行の伸びる余白は、高さに上限があるときだけ余りを分けます。Scaffold
  の本体のように上限のある場所では、伸びる余白を含む文書は高さいっぱいに広がり、
  スクロールの中では高さを取りません。伸びる余白を含む横並びのセルは、行の高さ
  まで伸びます。
- 横スクロールのビューの中のように幅に上限がない場所では、横並びのセルは中身の
  幅に縮みます。列が揃わなくなり、寄せの記号も効きません。
- 表は、スクリーンリーダー向けの行と列の情報をまだ持っていません。
- ウィジェットとして描いた区間は、そのウィジェットが文字を持っていない限り、
  選択してコピーしても何も入りません。

## そのほかの情報

- バグの報告と要望：
  [GitHub issues](https://github.com/SugaiMasayoshi/natural_block_flutter/issues)
- なぜこう作られているか：[doc/design.md](doc/design.md)
