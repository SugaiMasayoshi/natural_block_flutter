# natural_block_flutter

[日本語](README.ja.md)

Flutter widgets that render [natural_block](https://github.com/SugaiMasayoshi/natural_block),
a lightweight markup language that leaves ordinary prose alone. Blocks,
rows, tables, alignment, spacers, semantic decoration and code become
`Column`, `Row`, `Table`, `Spacer` and selectable `Text.rich` widgets,
colored to match the text around them.

See the [natural_block README](https://github.com/SugaiMasayoshi/natural_block#readme)
for the syntax.

## What it looks like

This source:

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

draws as:

![The source above, drawn by NaturalBlockView](doc/showcase.png)

## Getting started

```
flutter pub add natural_block_flutter
```

`natural_block` is re-exported, so one import also names the node types and
`SpanDecoration`.

## Usage

```dart
import 'package:material_ui/material_ui.dart';
import 'package:natural_block_flutter/material.dart';
import 'package:natural_block_flutter/natural_block_flutter.dart';

class Example extends StatelessWidget {
  const Example({super.key});

  @override
  Widget build(BuildContext context) {
    return NaturalBlockView(
      source: '=:++*Heading\n:!Out of stock:! today\n^<Item^>Price^',
      theme: const NaturalBlockTheme().resolve(Theme.of(context).colorScheme),
    );
  }
}
```

`NaturalBlockView` takes:

- `source` -- the markup to render.
- `theme` -- a `NaturalBlockTheme`; see "Theme" below.
- `builders` -- a `NaturalBlockBuilders` that replaces the widget for a kind
  of node.
- `customRuns` -- handlers for inline customs (`` @`...` ``). Empty by
  default, so inline customs are styled but inert.
- `customBlocks` -- handlers for custom blocks (`` @``` ``); see "Custom
  blocks" below.

`customRuns`, `customBlocks` and `builders` must be `const`; the analyzer
warns when they are not. Write handlers and builders as top-level functions.

Wrap the view in a `SelectionArea` to make the text selectable across
blocks and cells.

To draw a `DocumentNode` already parsed, for instance one read first for its
settings, use `NaturalBlockView.document(document: document)`. It takes
`document` in place of `source` and is otherwise the same.

## Theme

```dart
NaturalBlockView(
  source: source,
  theme: const NaturalBlockTheme(
    base: TextStyle(fontSize: 20),
    striped: true,
  ),
);
```

Write only what you want to change. `striped: true` bands table rows
instead of ruling them.

The view takes the colors a theme leaves open from the text color, so dark
mode follows: red for `:!` and green for `:%`, as light as suits the text,
and a faint shade of the text color for the rules, the stripe and the code
background. Set them first with `fillColors(negative:, positive:, rule:,
stripe:, rawBackground:)` to choose them. A custom is underlined.

In a Material app, `resolve(scheme)` from
`package:natural_block_flutter/material.dart` takes the colors from a
`ColorScheme`: the error color for `:!`, a green toned for the brightness
for `:%`, the primary color for a custom, and the scheme's colors for the
rules, the stripe and the code background. The tone and custom styles are
laid over these, so one that names no color keeps the scheme's.

| Field | Controls |
|---|---|
| `base`, `negative`, `positive`, `emphasis`, `custom` | Text styles for each decoration |
| `fontScale` | How many times the size around it each `:+` / `:-` step draws; `FontScale.steps(1.2)`, 1.2 per step, by default, with `min:` and `max:` to bound the scale |
| `tableCellPadding`, `tableBorder`, `striped`, `tableStripe` | Tables |
| `raw`, `rawPadding`, `rawDecoration`, `rawScrollsHorizontally` | Code regions |

`styleFor(decoration, baseSize: ..., kind: ...)` gives the style a run is
drawn with. `kind` is the look of the kind of run, such as `custom` for a
custom run.
With a `height` in `base`, the space it adds around a line stays the same
number of pixels at every `:+` and `:-` size, so a large line carries no
wider gap than a body line.
The color of `rawDecoration` also backs code inside a line. The default `raw`
fonts have no Japanese, so Japanese in code is drawn in another font and its
backing stands taller than the Latin beside it; for such text, set `raw` to
a monospace font that has both, such as BIZ UDGothic. To turn a border
or box off, pass `const TableBorder()` or `const BoxDecoration()`.

## Inline customs

Your handlers decide what the payload of an `` @`...` `` means. Each
custom is offered to the handlers in `customRuns` in order, and a handler
declines by returning `null`.

### Tappable text

```dart
RunRendering? links(CustomRun run) {
  if (!run.text.startsWith('https://')) return null;
  return tappableText(
    run,
    onTap: (context) {
      // e.g. launchUrl(Uri.parse(run.text)) with url_launcher.
    },
  );
}

NaturalBlockView(source: source, customRuns: const [links]);
```

`onTap` receives the line's `BuildContext` at the time of the tap.

### Your own spans

A handler returns the span to put in the line and a `dispose` that releases
what the span holds:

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

- `dispose` is required. Release every recognizer you create there, and pass
  `() {}` when there is nothing to release.
- `widgetRun(child)` draws a widget in the line, centred on the text. Give
  the child a bounded height.
- `run.style` is the style the run would have been drawn with;
  `run.decoration` is what the source said about it.
- `run.withContext` gives the line's `BuildContext` for later, such as a
  tap. Calling it while drawing asserts.

### Images

An image is written as an inline custom with the payload `image(<url>)`:

```dart
NaturalBlockView(
  source: '@`image(https://example.com/a.png)`',
  customRuns: const [NaturalBlockImages.network],
);
```

- `NaturalBlockImages.network` draws network URLs. It is off until
  included, because drawing a remote image tells a third party the document
  was opened.
- `NaturalBlockImages.local` draws local files, and declines on the web.
  Include it only for documents you trust to name files on the reader's
  machine.
- Write Windows paths with forward slashes: `image(C:/Users/you/a.png)`.
- Relative paths are declined by both. Put a handler of your own in front
  to resolve them:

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

  To read a file the app resolved, from the document's folder for instance,
  pass it as `path`:
  `NaturalBlockImages.localImage(run.text, run.style, path: resolved)`
  keeps the size written and shows the payload as written when the file is
  missing.

  For an image outside the document, such as a page's background,
  `NaturalBlockImages.imageOf(source, fit: BoxFit.cover)` draws a URL or a
  file path as `fit` places it, and gives null for a relative path, or for
  a file on the web.

- An image takes its own size, or less where its space is narrower. Size it
  with `width:` and `height:`, in logical pixels or as `fill` for all the
  space there is.

  ```text
  @`image(photos/a.png, width: 800)`
  @`image(photos/a.png, height: fill)`
  @`image("https://example.com/a,b.png", width: 400, height: 300)`
  ```

  With one of them, the other follows the image's shape; with both, the
  image fits inside them, keeping its shape. Either way it never grows past
  its space. The decoration around it (`:+` / `:-`) does not size it.
- A custom block draws an image too when its payload is `image(...)`:
  include `NaturalBlockImages.networkBlock` or `localBlock` in
  `customBlocks`. A block with lines written in it is declined, so the
  lines still read. A block with a payload it cannot read and no lines
  draws nothing once declined.
- A payload it cannot read is declined, not drawn: two sources, a name
  other than `width` and `height`, or a size that is neither a positive
  number nor `fill`. It shows as written, so a slip like `widht: 800` is
  seen.

### A payload convention

This is a convention, not a rule.

| Text | Meaning |
|---|---|
| `https://...` | an external URL |
| `#name` | a target in the same document |
| `path#name` | a target in another document |
| `@name` | a mention |
| `image(<url>)` | an image |

Keep payloads human-readable: an app that does not recognise one still shows
it as text.

For a payload of your own that takes an argument, follow `image(...)`:
`payloadArgument(run.text, 'note')` gives what is inside `note(...)`, or null
when the payload is not one. It works in a handler and on text picked out of
the tree alike. Separate several values with commas and read them with
`readArguments`; a value written `name: value` has a name. Declining a
payload with an argument it cannot read, or a name it does not know, shows
its writer the text as written.

## Custom blocks

A custom block (`CustomNode`), written with `` @``` `` at the start of a
line, is offered to the `customBlocks` handlers in order as a
`CustomBlock`, and the first to return a widget draws it. What follows the
fence on its line is its `payload`, and the lines after it its `text`. One
no handler draws shows its `text` as a raw block, and nothing when that is
empty, so what was written still reads in an app that does not know it.

```dart
Widget? notes(CustomBlock block) => switch (payloadParts(block.payload)) {
  (name: 'note', argument: _) => const SizedBox.shrink(),
  _ => null,
};

NaturalBlockView(source: source, customBlocks: const [notes]);
```

- `block.style` is what a custom run with the block's decoration would be
  drawn with, its size resolved; use it to show the payload as text.
- A block handler returns a widget, so unlike an inline one it has nothing
  to release later.
- `unclaimedBlock(block)` gives what a block no handler draws looks like.

## Builders

`NaturalBlockBuilders` has one builder per kind of node: `row`, `cell`,
`column`, `table`, `tableCell`, `text`, `raw`, `custom` and `spacer`. Each
defaults to the one that draws that kind as usual, so you name only what
you change. The
default `spacer` is a `SpacerNodeView`, sharing out the height left over,
with its `child` drawn in that height; another widget, such as a gap of a
fixed height, can take its place:

```dart
Widget spacedText(TextNode node, NaturalBlockScope scope) => Padding(
  padding: const EdgeInsets.only(bottom: 8),
  child: buildTextNode(node, scope),
);

const builders = NaturalBlockBuilders(text: spacedText);
```

- The default builders and their widgets are exported to delegate to or
  reuse.
  - Builders: `buildRowNode`, `buildCellNode`, `buildColumnNode`,
    `buildTableNode`, `buildTableCellNode`, `buildTextNode`, `buildRawNode`,
    `buildCustomNode`, `buildSpacerNode`
  - Widgets: `RowNodeView`, `ColumnNodeView`, `TableNodeView`,
    `TextNodeView`, `RawNodeView`, `CustomNodeView`, `SpacerNodeView`
- A `SpacerNodeView` takes height only when a `SpacerRoom` above it says
  the column's height has an upper bound. In a column of your own, tell its
  spacers with a `SpacerRoom`.
- Recurse into children with `buildLayouts(node.children, scope)` or
  `buildContents(node.children, scope)`, so they keep the same theme,
  builders and handlers.
- A builder gets no `BuildContext`. To read an inherited widget, return a
  `Builder`, so Flutter redraws only that part when it changes.

## Reading what was written from what was drawn

Each run in a line, and each raw block, is drawn as a `NodeSpan` holding
its node; a span a handler returns goes inside its run's `NodeSpan`.
`NodeSpan.at(paragraph.text, offset)` finds the node from a character's
position in a `RenderParagraph`, so what reads the drawn result gets the
decoration as written rather than guessing it from the style.

```dart
final node = NodeSpan.at(paragraph.text, offset)?.node;
if (node is InlineNode) print(node.decoration);
```

## Limitations

- A spacer, a line of `|` alone, shares out height only where the height has
  an upper bound. Under one, such as a Scaffold's body, a document with a
  spacer fills the height; inside a scroll view, the spacer takes none. A
  row's cell that holds a spacer stretches to the row's height.
- Where the width is unbounded, such as in a horizontal scroll view, row
  cells shrink to their content: columns no longer line up and alignment
  markers have no effect.
- Tables have no row and column semantics for screen readers yet.
- A run drawn as a widget copies as nothing when selected, unless the
  widget holds text.

## Additional information

- Bugs and feature requests:
  [GitHub issues](https://github.com/SugaiMasayoshi/natural_block_flutter/issues).
- Why it is built this way: [doc/design.md](doc/design.md) (in Japanese).
