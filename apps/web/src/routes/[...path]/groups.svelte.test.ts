import { expect, test } from 'vitest';
import { render } from 'vitest-browser-svelte';
import Groups from './+page.svelte';

test('the empty list explains what a group is', async () => {
  const screen = await render(Groups);

  await expect
    .element(
      screen.getByText(
        'People in a group track shared costs, like meals and hotels on a trip.',
      ),
    )
    .toBeVisible();
  await expect.element(screen.getByRole('button')).not.toBeInTheDocument();
});
