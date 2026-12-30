import type { EditorModel } from '#src/EditorDefinition';

/** What the editor says of a tool: whether it is being looked for, available, unavailable on a machine that could have it, or not offered in a demo; the words for it; and its version, where it is available. */
export interface Tool {
  readonly state: 'looking' | 'available' | 'unavailable' | 'notOffered';
  readonly words: string;
  readonly version: string | null;
}

/** Says of Git what the editor found, as the onboarding and the settings both show it. */
export const gitOf = ({ setup, checkingSetup }: EditorModel): Tool => {
  if (setup === null || checkingSetup)
    return { state: 'looking', words: 'Looking for Git…', version: null };
  if (setup._tag === 'Demo')
    return { state: 'notOffered', words: 'Git tool is not offered in demo.', version: null };
  return setup.git === null
    ? {
        state: 'unavailable',
        words: 'Git tool is not available on this machine.',
        version: null,
      }
    : {
        state: 'available',
        words: 'Git tool is available on this machine.',
        version: setup.git,
      };
};
