import { Schema } from 'effect';

import { recorded, withPackageDialog } from '#src/Changes';
import * as Design from '#src/Design';
import * as Distribution from '#src/Distribution';
import { EditorDef, type EditorModel, boundsOfBox } from '#src/EditorDefinition';
import * as Geometry from '#src/Geometry';

/**
 * Gives where a node of the distribution of the design lies on the canvas, or none where the design has no such node.
 *
 * @param model What the editor holds.
 * @param node The node.
 */
const positionOf = (model: EditorModel, node: Distribution.Node): Design.Position | undefined =>
  model.design.package === undefined
    ? undefined
    : node === 'package'
      ? Distribution.packagePositionOf(model.design, model.design.boxes.map(boundsOfBox))
      : model.design.package.registries?.find((placed) => placed.registry === node)?.position;

/**
 * Gives the design with a node of its distribution placed on the canvas.
 *
 * @param node The node.
 * @param position Where the top left corner of the node lies.
 */
const placing = (node: Distribution.Node, position: Design.Position) =>
  node === 'package' ? Design.movePackage(position) : Design.moveRegistry(node, position);

/** The update of the distribution of the design on the canvas: the node of the package or of a registry dragged by its header, and the dialog of the package opened by a click on a node. */
export const distributionUpdate = {
  PressedNode: EditorDef.update('PressedNode', ($, { node, x, y }) => {
    const origin = positionOf($.model, node);
    return origin === undefined
      ? $.model
      : $.evolve({
          carrying: { node, pointer: { x, y }, origin },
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
    const before = placing(carrying.node, carrying.origin)($.model.design);
    return $.evolve({
      ...(Schema.toEquivalence(Design.Design)(before, $.model.design)
        ? {}
        : recorded({ ...$.model, design: before }, null)),
      carrying: null,
    });
  }),
  // The browser took the press over, so the node goes back to where it lay.
  CancelledNode: EditorDef.update('CancelledNode', ($) =>
    $.model.carrying === null
      ? $.model
      : $.evolve({
          design: placing($.model.carrying.node, $.model.carrying.origin),
          carrying: null,
          dragged: false,
        }),
  ),
  // A click that ends a drag opens nothing, and the next one opens the dialog again.
  ClickedNode: EditorDef.update('ClickedNode', ($) =>
    $.model.dragged
      ? $.evolve({ dragged: false })
      : $.model.design.package === undefined
        ? $.model
        : $.evolve(withPackageDialog($.model)),
  ),
};
