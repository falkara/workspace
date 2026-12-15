import { Array, Option } from 'effect';
import { Command } from 'effect/ui';
import { HtmlCommand } from 'effect/ui/html';

import { canvas } from '#src/CanvasView';
import { recorded, withBox, withToast } from '#src/Changes';
import * as Design from '#src/Design';
import * as Distribution from '#src/Distribution';
import {
  EditorDef,
  EditorMessage,
  type EditorModel,
  activeOf,
  groupAt,
  groupKey,
  groupsOf,
  isOpen,
  itemsOf,
  middleOf,
  placementOf,
  targetModuleOf,
  toCanvas,
} from '#src/EditorDefinition';
import * as Geometry from '#src/Geometry';
import { NamePackage } from '#src/PackageName';
import * as Palette from '#src/Palette';
import { paletteItem, searchField } from '#src/PaletteView';

/** Where a box of a primitive chosen in the palette is placed: in the middle of the free canvas, `middleOf`, where the browser has given the size of the canvas panel, else a little down and to the right of the last from the top left corner of the view; on the grid, and moved down and to the right by two steps until no box of the design lies exactly there, so that it never hides one. */
const insertionOf = (model: EditorModel, primitive: Palette.Primitive): Design.Position => {
  const start = Geometry.snap(
    model.panel === null
      ? {
          x:
            -model.view.x / model.view.zoom +
            Geometry.firstBoxOffset +
            Geometry.nextBoxOffset * (model.placed % Geometry.nextBoxCount),
          y:
            -model.view.y / model.view.zoom +
            Geometry.firstBoxOffset +
            Geometry.nextBoxOffset * (model.placed % Geometry.nextBoxCount),
        }
      : {
          x:
            (middleOf(model, model.panel).x - model.view.x) / model.view.zoom -
            Geometry.boxWidth / 2,
          y:
            (middleOf(model, model.panel).y - model.view.y) / model.view.zoom -
            (Geometry.headerHeight +
              Geometry.portHeight * Math.max(primitive.inputs.length, primitive.outputs.length)) /
              2,
        },
  );
  // The first place down the diagonal from the start where no box lies exactly; there is one among as many places as there are boxes and one more.
  return Option.getOrElse(
    Array.findFirst(
      Array.makeBy(model.design.boxes.length + 1, (step) => ({
        x: start.x + Geometry.nextBoxOffset * step,
        y: start.y + Geometry.nextBoxOffset * step,
      })),
      (place) =>
        !model.design.boxes.some((box) => box.position.x === place.x && box.position.y === place.y),
    ),
    () => start,
  );
};

/** The update of the palette: a primitive placed by a click, by Enter or by a drag, the search, the groups and the pins, the keys of the list, and the width and the fold of the palette. */
export const paletteUpdate = {
  // A box of the primitive where `insertionOf` places it, in view however the canvas is panned and zoomed, in one step of the history. A name the palette does not offer places nothing. The click a pointer sends as it ends a drag places nothing of its own: the drag placed its box, or gave it up.
  ClickedPrimitive: EditorDef.update('ClickedPrimitive', ($, { primitive, pointer }) =>
    pointer && $.model.dragged
      ? $.evolve({ dragged: false })
      : Option.match(Palette.find(primitive), {
          onNone: () => $.model,
          onSome: (found) =>
            $.evolve({
              ...withBox($.model.placed, found, insertionOf($.model, found)),
              ...recorded($.model, null),
            }),
        }),
  ),
  // A declaration chosen in the palette is exported by the library of the design from the module chosen, `targetModuleOf`, the module selected, or that of the declaration selected, else the first, as no module is made for it, its box laid out in the group of the module, by its name in Lean alone, as the binding states its name in the package and its comments, in one step of the history; a library that holds no module says to add one first, and a design that is no library, or exports it already, stays as it is. The click that ends a drag of it adds nothing more, as the drop placed it.
  ClickedPaletteDeclaration: EditorDef.update(
    'ClickedPaletteDeclaration',
    ($, { declaration, pointer }) => {
      if (pointer && $.model.dragged) return $.evolve({ dragged: false });
      const path = targetModuleOf($.model);
      if (path === undefined)
        return $.model.design.package?.kind === 'library'
          ? $.evolve(
              withToast(
                $.model,
                'error',
                'Add a module to the library first, by Add module in the menu of the canvas, then choose the declaration or drop it on the module.',
              ),
            )
          : $.model;
      return Option.match(Palette.findDeclaration(declaration), {
        onNone: () => $.model,
        onSome: (found) => {
          const design = Design.addDeclaration(
            { declaration: found.declaration },
            path,
          )($.model.design);
          return design === $.model.design
            ? $.model
            : $.evolve({ design: () => design, ...recorded($.model, null) });
        },
      });
    },
  ),
  // Package chosen in the palette draws the name of the package to start, as a design ships as one package at most; a design that has one already stays as it is.
  ClickedPalettePackage: EditorDef.update('ClickedPalettePackage', ($) =>
    $.model.design.package === undefined
      ? $.evolve({}).run(NamePackage.make({ start: false }))
      : $.model,
  ),
  PressedPaletteDeclaration: EditorDef.update(
    'PressedPaletteDeclaration',
    ($, { declaration, x, y }) =>
      $.evolve({
        placingDeclaration: { declaration, press: { x, y }, pointer: { x, y } },
        dragged: false,
      }),
  ),
  // The press is a drag once the pointer goes farther than the drag threshold from where it pressed, and the group of the module under the pointer is highlighted as the one the declaration would be dropped on.
  MovedPaletteDeclaration: EditorDef.update('MovedPaletteDeclaration', ($, { x, y }) => {
    const placing = $.model.placingDeclaration;
    if (placing === null) return $.model;
    return $.evolve({
      placingDeclaration: { ...placing, pointer: { x, y } },
      dragged:
        $.model.dragged ||
        Math.hypot(x - placing.press.x, y - placing.press.y) > Geometry.dragThreshold,
    });
  }),
  // A drag dropped on the group of a module exports the declaration from that module, its box where it was dropped, drawn to the grid, in one step of the history; dropped where no group lies, it exports nothing, as no module is made for it. A press that stays a click leaves it to the click.
  ReleasedPaletteDeclaration: EditorDef.update('ReleasedPaletteDeclaration', ($, { x, y }) => {
    const placing = $.model.placingDeclaration;
    if (placing === null || !$.model.dragged) return $.evolve({ placingDeclaration: null });
    const point = toCanvas($.model, { x, y });
    const group = groupAt($.model, point);
    return Option.match(
      Option.all([Palette.findDeclaration(placing.declaration), Option.fromNullishOr(group)]),
      {
        onNone: () => $.evolve({ placingDeclaration: null }),
        onSome: ([found, onto]) => {
          const design = Design.addDeclaration(
            { declaration: found.declaration },
            onto.path,
            Distribution.withinGroup(
              Geometry.attract({ x: point.x - onto.bounds.x, y: point.y - onto.bounds.y }),
            ),
          )($.model.design);
          return design === $.model.design
            ? $.evolve({ placingDeclaration: null })
            : $.evolve({
                design: () => design,
                ...recorded($.model, null),
                placingDeclaration: null,
              });
        },
      },
    );
  }),
  CancelledPaletteDeclaration: EditorDef.update('CancelledPaletteDeclaration', ($) =>
    $.evolve({ placingDeclaration: null, dragged: false }),
  ),
  ChosePaletteTab: EditorDef.update('ChosePaletteTab', ($, { tab }) =>
    $.evolve({ paletteTab: tab }),
  ),
  // The laws of a module unfold under their row, or fold back into it.
  ToggledPaletteLaws: EditorDef.update('ToggledPaletteLaws', ($, { path }) =>
    $.evolve({
      lawsOpen: (open) =>
        open.includes(path) ? open.filter((each) => each !== path) : [...open, path],
    }),
  ),
  // The press may become a drag that places a box.
  PressedPrimitive: EditorDef.update('PressedPrimitive', ($, { primitive, x, y }) =>
    $.evolve({
      placing: { primitive, press: { x, y }, pointer: { x, y }, panel: null },
      dragged: false,
    }),
  ),
  CompletedMeasurePlacing: EditorDef.update('CompletedMeasurePlacing', ($, { panel }) =>
    $.evolve({ placing: (placing) => (placing === null ? null : { ...placing, panel }) }),
  ),
  // The box follows the pointer once it goes farther than the drag threshold from where it pressed, which makes the press a drag. A pointer event says where the pointer is in the viewport alone, so the canvas panel is measured then, which tells whether the pointer is over the canvas and with the view places it there; a press that stays a click measures nothing.
  MovedPrimitive: EditorDef.update('MovedPrimitive', ($, { x, y }) =>
    $.model.placing === null
      ? $.model
      : $.model.dragged ||
          Math.hypot(x - $.model.placing.press.x, y - $.model.placing.press.y) <=
            Geometry.dragThreshold
        ? $.evolve({ placing: { ...$.model.placing, pointer: { x, y } } })
        : $.evolve({ placing: { ...$.model.placing, pointer: { x, y } }, dragged: true }).run(
            HtmlCommand.measure(canvas, (rect) =>
              EditorMessage.CompletedMeasurePlacing({
                panel: Option.match(rect, {
                  onNone: () => null,
                  onSome: (rect) => ({
                    x: rect.x,
                    y: rect.y,
                    width: rect.width,
                    height: rect.height,
                  }),
                }),
              }),
            ),
          ),
  ),
  // A drag released over the canvas places the box where it followed the pointer to; released anywhere else, it places nothing. A press that never became a drag is a click, which the browser sends next. A name the palette does not offer places nothing.
  ReleasedPrimitive: EditorDef.update('ReleasedPrimitive', ($, { x, y }) =>
    $.model.placing === null
      ? $.model
      : Option.match(
          Option.all([
            Palette.find($.model.placing.primitive),
            placementOf({ ...$.model, placing: { ...$.model.placing, pointer: { x, y } } }),
          ]),
          {
            onNone: () => $.evolve({ placing: null }),
            onSome: ([found, place]) =>
              $.evolve({
                ...withBox($.model.placed, found, place),
                ...recorded($.model, null),
                placing: null,
              }),
          },
        ),
  ),
  CancelledPrimitive: EditorDef.update('CancelledPrimitive', ($) =>
    $.evolve({ placing: null, dragged: false }),
  ),
  // The palette offers the boxes of the mode chosen from then on, and the design keeps every box it holds, of whatever mode, as nothing placed is taken away by a choice of the palette.
  ChoseMode: EditorDef.update('ChoseMode', ($, { mode }) => $.evolve({ mode })),
  UpdatedSearch: EditorDef.update('UpdatedSearch', ($, { search }) => $.evolve({ search })),
  PressedSearchKey: EditorDef.update('PressedSearchKey', ($) =>
    $.run(HtmlCommand.Focus.make({ ref: searchField }).pipe(Command.asNoop)),
  ),
  // The first primitive the palette shows for the search, at the top of its first group, is placed as a click on it places it, so that a box is found and placed without leaving the keyboard; a search that shows none places nothing.
  SubmittedSearch: EditorDef.update('SubmittedSearch', ($) =>
    Option.match(
      Array.findFirst(
        groupsOf($.model).flatMap(({ primitives }) => primitives),
        () => true,
      ),
      {
        onNone: () => $.model,
        onSome: (primitive) =>
          $.evolve({
            ...withBox($.model.placed, primitive, insertionOf($.model, primitive)),
            ...recorded($.model, null),
          }),
      },
    ),
  ),
  // Arrow down goes from the search to the first row it shows.
  PressedSearchDown: EditorDef.update('PressedSearchDown', ($) =>
    Option.match(
      Array.findFirst(itemsOf($.model), ({ primitive }) => primitive !== null),
      {
        onNone: () => $.model,
        onSome: ({ key }) =>
          $.evolve({ active: key }).run(
            HtmlCommand.Focus.make({ ref: paletteItem(key) }).pipe(Command.asNoop),
          ),
      },
    ),
  ),
  // Escape in the search clears it and gives focus back to the canvas, where the work is.
  PressedSearchEscape: EditorDef.update('PressedSearchEscape', ($) =>
    $.evolve({ search: '' }).run(HtmlCommand.Focus.make({ ref: canvas }).pipe(Command.asNoop)),
  ),
  // The button that clears the search is gone with the search, so focus stays in the search, to write another.
  ClickedClearSearch: EditorDef.update('ClickedClearSearch', ($) =>
    $.evolve({ search: '' }).run(HtmlCommand.Focus.make({ ref: searchField }).pipe(Command.asNoop)),
  ),
  ToggledGroup: EditorDef.update('ToggledGroup', ($, { group, open }) =>
    $.evolve({
      collapsed: (collapsed) =>
        open
          ? collapsed.filter((closed) => closed !== group)
          : [...collapsed.filter((closed) => closed !== group), group],
    }),
  ),
  // A pinned primitive is unpinned, and any other pinned after the others; either way it keeps its row in its category, so that no row there moves.
  ClickedPin: EditorDef.update('ClickedPin', ($, { primitive }) =>
    $.evolve({
      pinned: (pinned) =>
        pinned.includes(primitive)
          ? pinned.filter((name) => name !== primitive)
          : [...pinned, primitive],
    }),
  ),
  FocusedPaletteItem: EditorDef.update('FocusedPaletteItem', ($, { key }) =>
    $.evolve({ active: key }),
  ),
  // The keys of the list of the palette, which is one stop of the order of focus: the arrows up and down, Home and End move between its items; the arrow left goes from a row to its group and closes an open group, and the arrow right opens a closed group and goes from an open one to its first row; P pins or unpins the primitive of a row; and any other letter or digit goes to the next row whose title starts with it. A group stays open while a search shows it.
  PressedPaletteKey: EditorDef.update('PressedPaletteKey', ($, { key }) => {
    const items = itemsOf($.model);
    const index = Math.max(
      items.findIndex((item) => item.key === activeOf($.model)),
      0,
    );
    const current = items[index];
    // Focus goes to an item, which becomes the active one.
    const goTo = (target: (typeof items)[number] | undefined) =>
      target === undefined
        ? $.model
        : $.evolve({ active: target.key }).run(
            HtmlCommand.Focus.make({ ref: paletteItem(target.key) }).pipe(Command.asNoop),
          );
    if (current === undefined) return $.model;
    if (key === 'ArrowDown') return goTo(items[index + 1]);
    if (key === 'ArrowUp') return goTo(items[index - 1]);
    if (key === 'Home') return goTo(items[0]);
    if (key === 'End') return goTo(items.at(-1));
    if (key === 'ArrowLeft')
      return current.primitive !== null
        ? goTo(items.find((item) => item.key === groupKey(current.group)))
        : $.model.search.trim() === '' && isOpen($.model, current.group)
          ? $.evolve({ collapsed: (collapsed) => [...collapsed, current.group] })
          : $.model;
    if (key === 'ArrowRight')
      return current.primitive === null && !isOpen($.model, current.group)
        ? $.evolve({
            collapsed: (collapsed) => collapsed.filter((closed) => closed !== current.group),
          })
        : current.primitive === null
          ? goTo(items[index + 1])
          : $.model;
    if (key.toLowerCase() === 'p')
      return current.primitive === null
        ? $.model
        : $.evolve({
            pinned: (pinned) =>
              current.primitive === null
                ? pinned
                : pinned.includes(current.primitive.name)
                  ? pinned.filter((name) => name !== current.primitive?.name)
                  : [...pinned, current.primitive.name],
          });
    // The next row after the active one, going round to the first, whose title starts with the letter.
    return goTo(
      [...items.slice(index + 1), ...items.slice(0, index + 1)].find(
        (item) => item.primitive?.title.toLowerCase().startsWith(key.toLowerCase()) === true,
      ),
    );
  }),
  // The edge of the palette follows the pointer from where it pressed, between the narrowest and the widest the palette is.
  PressedPaletteEdge: EditorDef.update('PressedPaletteEdge', ($, { x }) =>
    $.evolve({ resizing: { pointer: x, from: $.model.paletteWidth } }),
  ),
  MovedPaletteEdge: EditorDef.update('MovedPaletteEdge', ($, { x }) =>
    $.model.resizing === null
      ? $.model
      : $.evolve({
          paletteWidth: Math.min(
            Math.max(
              $.model.resizing.from + x - $.model.resizing.pointer,
              Geometry.paletteWidths.minimum,
            ),
            Geometry.paletteWidths.maximum,
          ),
        }),
  ),
  ReleasedPaletteEdge: EditorDef.update('ReleasedPaletteEdge', ($) => $.evolve({ resizing: null })),
  PressedPaletteEdgeArrow: EditorDef.update('PressedPaletteEdgeArrow', ($, { key }) =>
    key === 'ArrowLeft' || key === 'ArrowRight'
      ? $.evolve({
          paletteWidth: Math.min(
            Math.max(
              $.model.paletteWidth + (key === 'ArrowLeft' ? -1 : 1) * Geometry.gridStep,
              Geometry.paletteWidths.minimum,
            ),
            Geometry.paletteWidths.maximum,
          ),
        })
      : $.model,
  ),
  // The person's own fold or unfold, which the window no longer undoes, `windowFolded`.
  ToggledRail: EditorDef.update('ToggledRail', ($) =>
    $.evolve({
      rail: (rail) => !rail,
      windowFolded: (folded) => ({ ...folded, palette: false }),
    }),
  ),
};
