import * as stylex from '@stylexjs/stylex';
import { Button } from 'effect/ui/kit';

import { EditorDef, EditorMessage, type PackagePreview } from '#src/EditorDefinition';
import * as Glyph from '#src/Glyph';
import { styled } from '#src/Styled';
import { common, icon } from '#src/ViewParts';

/** The styles of the preview of the package. Every length and color comes from `stylex.env`, which the Vite config works out with Falkara Presentation. */
const styles = stylex.create({
  // The title of the preview, what it awaits or holds, and its close in one row.
  head: {
    display: 'flex',
    alignItems: 'center',
    gap: stylex.env.space.one,
  },
  // The row over the text of the file shown, apart from the files above it.
  fileHead: {
    marginBlockStart: stylex.env.space.two,
  },
  // The path of the file shown, in the mono of paths.
  path: {
    marginBlock: 0,
    fontFamily: stylex.env.font.mono,
  },
  // The files of the package, one row each, in the mono of paths.
  files: {
    marginBlock: stylex.env.space.one,
    padding: 0,
    listStyle: 'none',
    fontFamily: stylex.env.font.mono,
    fontSize: stylex.env.fontSize.small,
  },
  // A row of the tree indented a step for every folder it lies in, the count of the folders, `--depth`, set by the row, as `stylex.env` is resolved as the build works out the values rather than in the browser.
  indented: {
    paddingInlineStart: `calc(${stylex.env.space.half} + var(--depth) * ${stylex.env.space.two})`,
  },
  depth: (depth: number) => ({
    '--depth': depth,
  }),
  // The room of the chevron beside a file, so that the glyphs of files and folders line up.
  spacer: {
    flexShrink: 0,
    width: 16,
  },
  // The file whose text is shown, washed as a row under the pointer is.
  chosenFile: {
    backgroundColor: stylex.env.color.wash,
  },
  // The text of the file chosen, every line numbered, scrolled sideways rather than wrapped, so that its lines read as written.
  text: {
    marginBlock: stylex.env.space.one,
    padding: stylex.env.space.oneAndHalf,
    overflow: 'auto',
    borderRadius: stylex.env.space.one,
    backgroundColor: stylex.env.color.raised,
    boxShadow: `inset 0 0 0 1px color-mix(in oklch, ${stylex.env.color.border} 35%, transparent)`,
    fontFamily: stylex.env.font.mono,
    fontVariantNumeric: 'tabular-nums',
    fontSize: stylex.env.fontSize.small,
    whiteSpace: 'pre',
    tabSize: 2,
  },
  line: {
    display: 'block',
  },
  // The number of a line, in a gutter that is not selected with it.
  gutter: {
    display: 'inline-block',
    width: '3ch',
    marginInlineEnd: stylex.env.space.two,
    color: stylex.env.color.mutedText,
    textAlign: 'end',
    userSelect: 'none',
  },
});

/** An entry of the tree of the files of a package: its name, its path from the folder of the package, and, for a folder, what it holds. */
export interface Entry {
  readonly name: string;
  readonly path: string;
  readonly children?: ReadonlyArray<Entry>;
}

/**
 * The tree of the files of a package from their paths, each folder before the files beside it and each in the order of its name, as a tree of files reads in an editor of code.
 *
 * @param paths The paths of the files from the folder of the package, apart by `/`.
 * @param folder The path of the folder the paths lie in, none for the folder of the package.
 */
export const treeOf = (paths: ReadonlyArray<string>, folder = ''): ReadonlyArray<Entry> => {
  const pathOf = (name: string) => (folder === '' ? name : `${folder}/${name}`);
  const folders = [
    ...new Set(paths.filter((path) => path.includes('/')).map((path) => path.split('/')[0] ?? '')),
  ].sort();
  const files = paths.filter((path) => !path.includes('/')).sort();
  return [
    ...folders.map((name) => ({
      name,
      path: pathOf(name),
      children: treeOf(
        paths
          .filter((path) => path.startsWith(`${name}/`))
          .map((path) => path.slice(name.length + 1)),
        pathOf(name),
      ),
    })),
    ...files.map((name) => ({ name, path: pathOf(name) })),
  ];
};

/**
 * The rows of a tree of files as they are drawn, each with how deep it lies, a folded folder without what it holds.
 *
 * @param entries The entries of the tree.
 * @param folded The paths of the folders folded.
 * @param depth How deep the entries lie, none for those of the folder of the package.
 */
export const rowsOf = (
  entries: ReadonlyArray<Entry>,
  folded: ReadonlyArray<string>,
  depth = 0,
): ReadonlyArray<{ readonly entry: Entry; readonly depth: number }> =>
  entries.flatMap((entry) => [
    { entry, depth },
    ...(entry.children === undefined || folded.includes(entry.path)
      ? []
      : rowsOf(entry.children, folded, depth + 1)),
  ]);

/** The preview of the package of a library, in the inspector in place of the outline: its title, a spinner while Lean writes it, how many files it holds, and its close; why Lean gave the design as it stands no files, in full, the files it gave before staying in sight; the tree of the files of the package, its folders folding by their chevron, a dot by each file that the last answer added or changed, and by a folded folder that holds one; and the text of the file chosen, every line numbered. */
export const preview = EditorDef.fragment((h, preview: PackagePreview) => {
  const chosen = preview.files.find((file) => file.path === preview.chosen);
  return [
    styled(h.div.key('head'), styles.head).children(
      styled(h.h2.key('title'), common.title).children('Package'),
      preview.loading
        ? styled(
            h.span
              .key('loading')
              .attrs({ role: 'status', 'aria-label': 'Lean writes the package' }),
            common.spinner,
          )
        : [],
      styled(h.span.key('count'), common.kind).children(
        preview.files.length === 0 && preview.loading
          ? 'Lean writes it…'
          : `${preview.files.length} ${preview.files.length === 1 ? 'file' : 'files'}`,
      ),
      styled(
        Button(h, { element: h.button.key('close'), onPress: EditorMessage.ClosedPreview() }).attrs(
          {
            'aria-label': 'Close the package',
            title: 'Close the package',
          },
        ),
        common.button,
        common.square,
        common.flat,
        common.pushEnd,
      ).children(icon(h, Glyph.controls.clear)),
    ),
    preview.refusals.map((refusal, index) =>
      styled(h.p.key(`refusal:${index}`), common.problem).children(refusal),
    ),
    styled(h.ul.key('files').attr('aria-label', 'Files of the package'), styles.files).children(
      rowsOf(treeOf(preview.files.map(({ path }) => path)), preview.folded).map(
        ({ entry, depth }) => {
          const isFolder = entry.children !== undefined;
          const folded = preview.folded.includes(entry.path);
          // A folder folded carries the dot of a file in it that the last answer changed, so that no change hides.
          const changed = isFolder
            ? folded && preview.changed.some((path) => path.startsWith(`${entry.path}/`))
            : preview.changed.includes(entry.path);
          return h.li.key(entry.path).children(
            styled(
              Button(h, {
                element: h.button.key('entry'),
                onPress: isFolder
                  ? EditorMessage.ToggledPreviewFolder({ path: entry.path })
                  : EditorMessage.ChosePreviewFile({ path: entry.path }),
              }).attrs({
                title: entry.path,
                'aria-expanded': isFolder ? (folded ? 'false' : 'true') : undefined,
                'aria-current': entry.path === preview.chosen ? 'true' : undefined,
              }),
              common.row,
              styles.indented,
              styles.depth(depth),
              entry.path === preview.chosen && styles.chosenFile,
            ).children(
              isFolder
                ? icon(h, Glyph.controls.chevron, !folded && common.chevronOpen)
                : styled(h.span, styles.spacer),
              icon(h, isFolder ? Glyph.controls.folder : Glyph.controls.document),
              styled(h.span, common.cut).children(entry.name),
              changed
                ? styled(
                    h.span.attrs({
                      role: 'img',
                      'aria-label': 'Changed',
                      title: 'Changed by the last edit',
                    }),
                    common.dirty,
                  )
                : [],
            ),
          );
        },
      ),
    ),
    // The file shown, by its path, with the button that copies its text.
    chosen === undefined
      ? []
      : styled(h.div.key('file'), styles.head, styles.fileHead).children(
          styled(h.span.attr('title', chosen.path), common.kind, common.cut, styles.path).children(
            chosen.path,
          ),
          styled(
            Button(h, {
              element: h.button.key('copy'),
              onPress: EditorMessage.ClickedCopyFile(),
            }).attrs({ 'aria-label': `Copy ${chosen.path}`, title: 'Copy the text of the file' }),
            common.button,
            common.pushEnd,
          ).children('Copy'),
        ),
    chosen === undefined
      ? []
      : styled(
          h.pre.key(`text:${chosen.path}`).attrs({
            role: 'group',
            tabindex: '0',
            'aria-label': `Text of ${chosen.path}`,
          }),
          styles.text,
        ).children(
          chosen.text
            .replace(/\n$/, '')
            .split('\n')
            .map((line, index) =>
              styled(h.span.key(`${index}`), styles.line).children(
                styled(h.span.attr('aria-hidden', 'true'), styles.gutter).children(
                  String(index + 1),
                ),
                line,
              ),
            ),
        ),
  ];
});
