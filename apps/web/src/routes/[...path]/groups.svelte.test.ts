import { page } from 'vitest/browser';
import { listenToScreen } from '../../lib/test/screen-reader';
import { expect, test } from 'vitest';
import { render } from 'vitest-browser-svelte';
import Groups from './+page.svelte';

test('the empty list explains what a group is', async () => {
  const screen = await render(Groups);

  await expect
    .element(
      screen.getByText(
        'A group is people who share costs, such as for a trip, a flat, or a dinner. Everything stays on this device.',
      ),
    )
    .toBeVisible();
});

test('a screen reader announces the settings link', async () => {
  await render(Groups);

  const speech = await listenToScreen((reader) => reader.nextLink());

  expect(speech).toContain('link, App settings');
});

test('the app name fits beside or above the gear with large text on a narrow screen', async ({
  onTestFinished,
}) => {
  onTestFinished(() => {
    document.documentElement.style.removeProperty('font-size');
  });
  await page.viewport(320, 600);
  document.documentElement.style.fontSize = '200%';
  const screen = await render(Groups);
  await document.fonts.ready;
  const appNameRange = document.createRange();
  appNameRange.selectNodeContents(screen.getByText('SumShare').element());

  expect(appNameRange.getClientRects()).toHaveLength(1);
  expect(document.documentElement.scrollWidth).toBe(320);
});
