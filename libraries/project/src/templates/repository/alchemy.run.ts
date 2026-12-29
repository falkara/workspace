import * as GitHub from '@alchemy.run/github';
import * as Alchemy from 'alchemy';
import { Effect } from 'effect';

// What the project has outside its files, which `npm run deploy` creates and keeps as declared here.
export default Alchemy.Stack(
  '{{repository}}',
  { providers: GitHub.providers(), state: Alchemy.localState() },
  Effect.gen(function* () {
    const repository = yield* GitHub.Repository('Repository', {
      owner: '{{owner}}',
      name: '{{repository}}',
      visibility: 'private',
    });

    return { repository: repository.htmlUrl };
  }),
);
