## Unreleased

- `NaturalBlockView.customBlocks` takes `BlockHandler`s. The default
  `custom` builder, `buildCustomNode`, draws a `CustomNodeView`, which
  offers the block to them as a `CustomBlock`, in order, as `customRuns`
  are offered an inline one; the first to return a widget draws it, and
  `unclaimedBlock` draws one none claims. `CustomBlock.style` is the style
  a custom run with its decoration would have, its size resolved.

- `NaturalBlockImages.networkBlock` and `localBlock` draw a block whose
  payload is `image(...)` and which has no lines in it.

- Breaking: `NaturalBlockImages.networkImage` and `localImage` take the
  payload and the style to show it in, not a `CustomRun`, so a block's
  handler can use them too.

- Breaking: `NaturalBlockView.customs` and `NaturalBlockScope.customs` are
  now `customRuns`, as they take handlers for custom runs only.

- Breaking: a table's cells are drawn in the alignment they hold, which the
  parser has already combined with their column's. A `tableCell` builder gets
  the parsed cell, with its `start` and `end`, and an empty `TableCellNode`
  where a row is short.

## 0.5.0

- Breaking: `NaturalBlockTheme.fontScaleFor`, a function, is now
  `fontScale`, a `FontScale`. `FontScale.steps(1.2, min:, max:)` scales by
  a step per `:+` / `:-` and compares by its numbers, so a theme built
  anew each build stays equal; subclass `FontScale` for any other curve.

- `NaturalBlockImages.imageOf(source, fit: ...)` draws a URL or a file path
  outside a document, such as a page's background.

- Each run in a line, and each raw block, is drawn as a `NodeSpan` that
  holds its node, with a handler's span inside its run's. `NodeSpan.at`
  finds the node for a character of a `RenderParagraph`, to read a drawn
  result's decoration as written.

- Breaking: the core no longer depends on Material.
  `NaturalBlockTheme.resolve(scheme)` moved to
  `package:natural_block_flutter/material.dart`, and `NaturalBlockView` no
  longer resolves from the ambient `ColorScheme`: the colors a theme leaves
  open are taken from the text color, a red and a green as light as suits it
  for the tones and a faint shade of it for the rules, the stripe and the
  code background. Call `resolve(Theme.of(context).colorScheme)` for the
  colors as before. `fillColors(negative:, positive:, rule:, stripe:,
  rawBackground:)` sets them without Material, and `custom` is underlined by
  default.

- Raw text, in a line or a block, draws with `styleFor` and `kind: raw`, as
  a custom does with `custom`, so the line height a `height` in `base` sets
  is worked out from the raw font.

- Breaking: an image is sized by `width:` and `height:` in its payload,
  `image(a.png, width: 800)`, in logical pixels or `fill`, where the `:+` /
  `:-` steps around it scaled it. With one, the other keeps the image's
  shape; with both, it fits inside them. The decoration around an image no
  longer sizes it. A payload with a second source, another name, or a size
  it cannot read is declined and shows as written. The source may be in
  `"…"`, for one with a comma in it, and spaces around it are trimmed.

- Breaking: built on natural_block's customs as raw regions with `@` before
  the fence. An inline custom, `` @`...` ``, still goes to the `customs`
  handlers. A custom block, `` @``` `` at the start of a line, goes to the
  new `custom` builder, whose default, `buildCustomNode`, draws its text as
  a raw block, and nothing when it is empty. A `switch` over the builders'
  kinds has to say what a custom block is.
- Breaking: built on natural_block's `CustomSpanNode`. A custom run is that
  node, which is what goes to the `customs` handlers, and
  `NaturalBlockTheme.styleFor` takes `kind`, the look of the kind of run,
  such as `custom` for a custom, where it took the custom marking from the
  `SpanDecoration`.
- Breaking: built on natural_block's one-line `TextNode`. `TextNodeView`
  draws one line as one `Text.rich`, so a blank line is a body line with no
  special case, and a `text` builder is called once for each line.
- A copy from a `SelectionArea` puts each line, block and cell on a line of
  its own, where Flutter joined them with nothing between. Blank lines are
  not copied.
- A blank line is as high as a line of body text, set by
  `NaturalBlockTheme.base`, where a blank line at the top of a block took
  the height of the text around the view, so two blank lines could differ
  in height.
- A table's cells line up on the baseline of their first lines, as a row's
  do, where they lined up at the top, so `:++` text beside `:+` text no
  longer floats above it. An empty cell stays at the top, and a table in a
  row's cell gives the row its first line's baseline.
- An image `NaturalBlockImages.localImage` reads from a `path` the app
  resolved is labelled with the source as the document writes it, where it
  was labelled with the resolved path: `image(photos/a.png)` stays
  `photos/a.png`.
- A raw block is drawn with its decoration, as a raw run is: ```` :++``` ````
  makes its code two steps larger, from `raw`'s size when it sets one, and a
  tone or emphasis colours or bolds it.

## 0.4.0

- Breaking: built on the `material_ui` package, where Flutter 3.50
  deprecates `package:flutter/material.dart`. `resolve` takes its
  `ColorScheme`, and `NaturalBlockView` finds its `Theme`, so an app moves
  to `material_ui` too, with `dart fix --apply --code=migrate_design_widgets`.
  Requires Flutter 3.47.
- Requires natural_block 0.4.0, whose code inside a line carries the
  decoration around it.
- With a `height` in `NaturalBlockTheme.base`, the space kept the same in
  pixels at every size is what the height adds to the font's own line
  height, where it was what it added to the font size. A large line no
  longer stands closer than its glyphs, so they stay off the next line.
- Code inside a line is drawn with the decoration around it, as natural_block
  now gives it: at the line's size, in its tone and weight, in `raw`'s font.
- The default `raw` falls back to Menlo, Consolas and Courier New where
  `monospace` is missing, so code is monospaced on Windows, macOS and iOS
  too, where it was drawn in the body font.

## 0.3.0

- Draws natural_block's spacer, a line of `|` alone: where the height has an
  upper bound, spacers share out what the content leaves, by their `flex`,
  and elsewhere take none. A row's cell may take up to the row's height,
  and one that grows into it, as a cell with a spacer does, runs from the
  top of the row; so `^Image^|\nCaption\n|^` centers the caption beside the
  image. The other cells still line up on their first baseline. Breaking:
  `RowNodeView` lays out its cells itself rather than through a `Row`. The new
  `spacer` builder draws a spacer: by default a `SpacerNodeView`, which
  takes the share when a `SpacerRoom` says there is one and draws its
  `child` there, and in its place any widget, such as a fixed gap.
- Breaking: a `NaturalBlockTheme` takes the colors it leaves open from a
  `ColorScheme` through `resolve`, which `NaturalBlockView` does with the
  ambient one, so a theme written with the constructor follows dark mode.
  The tone and custom styles are laid over the scheme's colors;
  `tableBorder` and `rawDecoration` are null until resolved, and `striped`
  bands tables. `fromColorScheme` and `fromContext` are gone: write
  `NaturalBlockTheme(striped: true)`, or `theme.resolve(scheme)` for a
  scheme other than the app's.
- Requires natural_block 0.3.0, whose row cells are `CellNode`s. The new
  `cell` builder draws one, by default stacking its blocks and spacers as a
  document's are.
- A blank line that ends a block, before the next one, is a body line high,
  where it took the height of the line above it, as large as a heading.
- Code inside a line takes `rawDecoration`'s color as its background, as a
  code block does, so it stands apart from the text around it.
- `NaturalBlockImages.networkImage` and `localImage` give the image the
  `network` and `local` handlers draw, as a widget, so an app can wrap it,
  to bound its size for one, and draw it with `widgetRun`.
- Breaking: a `:+` / `:-` step scales an image from the size its space
  leaves it, where it scaled the image's own size before the space bounded
  it. A `:-` now shrinks an image wider than its space, and a `:+` stops at
  the space. `NaturalBlockImages.scaleOf` is gone.
- `NaturalBlockImages.localImage` takes a `path` the app resolved, from the
  document's folder for one, and still shows the payload as written when
  the file cannot be drawn.
- natural_block's `payloadArgument(payload, name)`, which reads a
  `name(<argument>)` payload, the shape `image(<source>)` has, is
  re-exported, so a handler reads `payloadArgument(run.text, 'note')`.
- `NaturalBlockView.document` draws a `DocumentNode` already parsed.
- With a `height` in `NaturalBlockTheme.base`, `:+` and `:-` keep the space
  it adds around a line the same in pixels, where it grew with the size. A
  large line no longer carries a wide gap, so blank lines read the same next
  to any size.
- A row's cells line up on the baseline of their first lines, where they
  lined up at the top. `^:++A^B^` now sets `B` on the line `A` stands on;
  cells whose first lines are the same size and font stay where they were.
- Breaking: `NaturalBlockTheme.fontScaleFor` sizes `:+` and `:-` as a ratio
  of the text around the view, 1.2 per step by default. It replaces
  `baseFontSize`, `fontSizeStep` and `minFontSize`; set the body size with
  `base: TextStyle(fontSize: ...)`, or leave it to the ambient text.
- Breaking: `NaturalBlockView` is sealed, and a view no longer exposes the
  `source` it was given. A test finds views with
  `find.bySubtype<NaturalBlockView>()`, since `find.byType` matches none.

## 0.2.0

- Requires natural_block 0.2.0, where `~` opens and closes a table only at
  the start of a line or of a row's cell.
- `fromColorScheme` and `fromContext` draw the positive tone green, toned
  for the brightness, instead of the scheme's `tertiary`, which can be as red
  as `error`.

## 0.1.0

- Initial release.
- `NaturalBlockView` renders a `natural_block` source as `Column`, `Row`,
  `Table` and selectable `Text.rich` widgets.
- `NaturalBlockTheme` maps tones, emphasis, size steps, tables and raw
  regions to styles, with `fromContext` for light and dark themes.
- `NaturalBlockBuilders` replaces the widget for any kind of node.
- `customs` handlers draw custom runs: `tappableText`, `widgetRun`, and
  `NaturalBlockImages.network` / `.local` for the `image(<url>)` convention.
