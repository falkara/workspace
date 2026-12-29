import { Schema } from 'effect';

import { recorded, selecting, selectingPackage } from '#src/Changes';
import * as Design from '#src/Design';
import * as Distribution from '#src/Distribution';
import {
  type Carried,
  EditorDef,
  type EditorModel,
  boundsOfBox,
  exportsOf,
  groupAt,
  layoutOf,
  leadingOf,
  toCanvas,
} from '#src/EditorDefinition';
import * as Geometry from '#src/Geometry';

/**
 * Gives where a node of the distribution of the design lies on the canvas, where the box of a declaration lies from the top left corner of the group of its module, where the group of a module lies from the top left corner of the frame, or where the corner of the group lies from where the group starts, its size, as the editor lays them out; none where the design has no such node, declaration or module.
 *
 * @param model What the editor holds.
 * @param node The node, the declaration, the module, or the corner of its group.
 */
const positionOf = (model: EditorModel, node: typeof Carried.Type): Design.Position | undefined => {
  if (model.design.package === undefined) return undefined;
  if (node === 'package')
    return Distribution.packagePositionOf(model.design, model.design.boxes.map(boundsOfBox));
  if (typeof node === 'string')
    return model.design.package.destinations?.find(
      (destination) => Design.placeOf(destination) === node,
    )?.position;
  const layout = Distribution.layoutOf(
    model.design,
    new Map(model.design.boxes.map((box) => [box.id, boundsOfBox(box)])),
    exportsOf(model),
    model.exportTarget,
  );
  if (layout === undefined) return undefined;
  // The corner of the frame lies as far from where the frame starts as the frame is large.
  if ('sizedPackage' in node)
    return { x: layout.package.bounds.width, y: layout.package.bounds.height };
  for (const group of layout.groups) {
    if ('module' in node && group.path === node.module)
      return {
        x: group.bounds.x - layout.package.bounds.x,
        y: group.bounds.y - layout.package.bounds.y,
      };
    // The corner of a group lies as far from where the group starts as the group is large.
    if ('sized' in node && group.path === node.sized)
      return { x: group.bounds.width, y: group.bounds.height };
    for (const card of group.cards)
      if ('declaration' in node && card.declaration === node.declaration)
        return { x: card.bounds.x - group.bounds.x, y: card.bounds.y - group.bounds.y };
  }
  return undefined;
};

/**
 * Gives the design with a node of its distribution placed on the canvas, the box of a declaration placed in the group of its module, never over its title, the group of a module placed in the frame, never over its header, or the group sized by its corner, never smaller than its title and one box.
 *
 * @param node The node, the declaration, the module, or the corner of its group.
 * @param position Where the top left corner of the node lies on the canvas, of the box from the top left corner of its group, of the group from the top left corner of the frame, or where the corner of the group lies from where the group starts.
 */
const placing = (node: typeof Carried.Type, position: Design.Position) =>
  node === 'package'
    ? Design.movePackage(position)
    : typeof node === 'string'
      ? Design.moveDestination(node, position)
      : 'declaration' in node
        ? Design.moveDeclaration(node.declaration, Distribution.withinGroup(position))
        : 'module' in node
          ? Design.moveModule(node.module, Distribution.withinFrame(position))
          : 'sizedPackage' in node
            ? Design.resizePackage(Distribution.frameSizeOf(position))
            : Design.resizeModule(node.sized, Distribution.groupSizeOf(position));

/**
 * Gives the design with what is being dragged back where it was pressed: the box of a declaration back in the module it was pressed in, where it lay there, as it may have moved into another module, and any other node where it lay.
 *
 * @param carrying What is being dragged.
 */
const backOf = (carrying: NonNullable<EditorModel['carrying']>) =>
  typeof carrying.node === 'object' && 'declaration' in carrying.node && carrying.home !== undefined
    ? Design.moveDeclarationTo(
        carrying.node.declaration,
        carrying.home.module,
        Distribution.withinGroup(carrying.home.position),
      )
    : placing(carrying.node, carrying.origin);

/** The update of the distribution of the design on the canvas: the node of the package or of a destination dragged by its header, the box of a declaration dragged in the group of its module, the group of a module dragged by its title in the frame, and the dialog of the package opened by a click on a node. */
export const distributionUpdate = {
  PressedNode: EditorDef.update('PressedNode', ($, { node, x, y }) => {
    const origin = positionOf($.model, node);
    if (origin === undefined) return $.model;
    // The box of a declaration keeps the module it was pressed in, where it lay there, and where the pointer pressed it from its corner, as it may move into another module as it is dragged.
    const module =
      typeof node === 'object' && 'declaration' in node
        ? Design.moduleOfDeclaration($.model.design, node.declaration)
        : undefined;
    const group =
      module === undefined
        ? undefined
        : layoutOf($.model)?.groups.find(({ path }) => path === module);
    const pressed = toCanvas($.model, { x, y });
    return $.evolve({
      carrying: {
        node,
        pointer: { x, y },
        origin,
        ...(module === undefined || group === undefined
          ? {}
          : {
              home: {
                module,
                position: origin,
                grab: {
                  x: pressed.x - group.bounds.x - origin.x,
                  y: pressed.y - group.bounds.y - origin.y,
                },
              },
            }),
      },
      dragged: false,
      menu: null,
      quickAdd: null,
    });
  }),
  // The node goes as far from where it lay as the pointer went from where it pressed, over the zoom, drawn to the grid, as a box is; the press is a drag once the pointer goes past the threshold.
  MovedNode: EditorDef.update('MovedNode', ($, { x, y }) => {
    const carrying = $.model.carrying;
    if (carrying === null) return $.model;
    const dragged =
      $.model.dragged ||
      Math.hypot(x - carrying.pointer.x, y - carrying.pointer.y) > Geometry.dragThreshold;
    if (!dragged) return $.model;
    // The box of a declaration over the group of another module moves into that module, held where it was pressed, so that it is seen where it would be dropped, and goes on from there.
    const node = carrying.node;
    if (typeof node === 'object' && 'declaration' in node && carrying.home !== undefined) {
      const point = toCanvas($.model, { x, y });
      const onto = groupAt(
        $.model,
        point,
        Design.moduleOfDeclaration($.model.design, node.declaration),
      );
      if (onto !== undefined) {
        const entered = Distribution.withinGroup(
          Geometry.attract({
            x: point.x - onto.bounds.x - carrying.home.grab.x,
            y: point.y - onto.bounds.y - carrying.home.grab.y,
          }),
        );
        return $.evolve({
          dragged: true,
          design: Design.moveDeclarationTo(node.declaration, onto.path, entered),
          carrying: { ...carrying, pointer: { x, y }, origin: entered },
        });
      }
    }
    const position = Geometry.attract({
      x: carrying.origin.x + (x - carrying.pointer.x) / $.model.view.zoom,
      y: carrying.origin.y + (y - carrying.pointer.y) / $.model.view.zoom,
    });
    return $.evolve({ dragged: true, design: placing(carrying.node, position) });
  }),
  // A drag is one step of the history as it ends, from the design before the press.
  ReleasedNode: EditorDef.update('ReleasedNode', ($) => {
    const carrying = $.model.carrying;
    if (carrying === null) return $.model;
    const before = backOf(carrying)($.model.design);
    // A group of a module dragged or sized leaves every group it pushed where it pushed it, so that nothing goes back as the drag ends.
    const pushed =
      leadingOf(carrying.node) === undefined
        ? []
        : (Distribution.layoutOf(
            $.model.design,
            new Map($.model.design.boxes.map((box) => [box.id, boundsOfBox(box)])),
            exportsOf($.model),
            $.model.exportTarget,
            leadingOf(carrying.node),
          )?.pushed ?? []);
    const design = pushed.reduce(
      (placed, { path, position }) => Design.moveModule(path, position)(placed),
      $.model.design,
    );
    return $.evolve({
      ...(Schema.toEquivalence(Design.Design)(before, design)
        ? {}
        : recorded({ ...$.model, design: before }, null)),
      design: () => design,
      carrying: null,
    });
  }),
  // The browser took the press over, so the node goes back to where it lay.
  CancelledNode: EditorDef.update('CancelledNode', ($) =>
    $.model.carrying === null
      ? $.model
      : $.evolve({
          design: backOf($.model.carrying),
          carrying: null,
          dragged: false,
        }),
  ),
  // A click that ends a drag selects nothing, and the next one selects the package again, whose properties the inspector shows.
  ClickedNode: EditorDef.update('ClickedNode', ($) =>
    $.model.dragged
      ? $.evolve({ dragged: false })
      : $.model.design.package === undefined
        ? $.model
        : $.evolve(selectingPackage($.model)),
  ),
  // A click on the box of a declaration selects it alone, as a click on a box does, and ends the drag it may have closed, which leaves the box selected too; the inspector shows the declaration.
  ClickedDeclaration: EditorDef.update('ClickedDeclaration', ($, { declaration }) =>
    $.evolve({ dragged: false, ...selecting(null), selectedDeclaration: declaration }),
  ),
  // A click on the frame where no box lies selects nothing, as a click on the canvas does, so that the frame is a canvas within the canvas; its header opens the dialog of the package.
  ClickedFrame: EditorDef.update('ClickedFrame', ($) =>
    $.model.dragged ? $.evolve({ dragged: false }) : $.evolve(selecting(null)),
  ),
  // The library exports the declaration no longer, its box taken off the frame, in one step of the history; nothing stays selected.
  ClickedRemoveDeclaration: EditorDef.update('ClickedRemoveDeclaration', ($, { declaration }) =>
    $.evolve({
      ...recorded($.model, null),
      design: Design.removeDeclaration(declaration),
      ...selecting(null),
    }),
  ),
  // A click on the title of the group of a module selects the module alone, and ends the drag it may have closed, which leaves it selected too; the inspector shows the module, where it is renamed.
  ClickedModule: EditorDef.update('ClickedModule', ($, { module }) =>
    $.evolve({ dragged: false, ...selecting(null), selectedModule: module }),
  ),
  // The library holds the module no longer, nor the declarations it exports, in one step of the history; nothing stays selected.
  ClickedRemoveModule: EditorDef.update('ClickedRemoveModule', ($, { module }) =>
    $.evolve({
      ...recorded($.model, null),
      design: Design.removeModule(module),
      ...selecting(null),
    }),
  ),
};
