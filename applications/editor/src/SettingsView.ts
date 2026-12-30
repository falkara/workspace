import * as stylex from '@stylexjs/stylex';
import { Button } from 'effect/ui/kit';

import { EditorDef, EditorMessage, type EditorModel } from '#src/EditorDefinition';
import * as Glyph from '#src/Glyph';
import { gitRow } from '#src/StartView';
import { styled } from '#src/Styled';
import { common, icon } from '#src/ViewParts';

/** The styles of the settings. Every length and color comes from `stylex.env`, which the Vite config works out with Falkara Presentation. */
const styles = stylex.create({
  // A short dialog, as wide as that of a new project.
  dialog: {
    width: 'min(34rem, calc(100vw - 2rem))',
  },
  // A section of the settings, its label over what it holds.
  section: {
    display: 'grid',
    gap: stylex.env.space.one,
    paddingInline: stylex.env.space.two,
    paddingBlockEnd: stylex.env.space.two,
  },
});

/** The settings, a modal dialog of sections, which Escape closes, as its button does: the tools the editor works with, looked for anew as the dialog opens, Git alone today, in the card the onboarding shows it in. */
export const settings = EditorDef.fragment((h, model: EditorModel) => {
  const open = model.dialog === 'settings';
  return styled(
    h.dialog.key('settings').attrs({ 'aria-label': 'Settings' }).modal(open),
    common.dialog,
    styles.dialog,
  )
    .on('cancel', EditorMessage.ClosedDialog())
    .children(
      open
        ? [
            styled(h.div.key('head'), common.dialogHead).children(
              styled(h.h2, common.title).children('Settings'),
              styled(h.span, common.pushEnd),
              styled(
                Button(h, {
                  element: h.button.key('close'),
                  onPress: EditorMessage.ClosedDialog(),
                }).attrs({ 'aria-label': 'Close', title: 'Close (Esc)' }),
                common.button,
                common.square,
                common.flat,
              ).children(icon(h, Glyph.controls.clear)),
            ),
            styled(h.section.key('tools'), styles.section).children(
              styled(h.h3, common.subheading, common.hintText).children('Tools'),
              gitRow(h, model),
            ),
          ]
        : [],
    );
});
