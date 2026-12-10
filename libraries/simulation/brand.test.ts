import { describe, expect, it } from '@effect/vitest';

import packageJson from '#package.json' with { type: 'json' };
import * as Entrypoint from '#src/Entrypoint';

describe('brand', () => {
  it('names a system after the name of the package, which the translator does not know', () => {
    expect(
      Entrypoint.Coalgebra.isCoalgebra({ [`~${packageJson.name}/Coalgebra`]: undefined }),
    ).toBe(true);
  });
});
