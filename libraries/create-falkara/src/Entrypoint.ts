#!/usr/bin/env node
import { NodeRuntime } from '@effect/platform-node';

import manifest from '#package.json' with { type: 'json' };
import * as CreateFalkara from '#src/CreateFalkara';

import * as Binary from '../../falkara/src/Binary';

NodeRuntime.runMain(Binary.run(manifest, CreateFalkara.command(manifest)));
