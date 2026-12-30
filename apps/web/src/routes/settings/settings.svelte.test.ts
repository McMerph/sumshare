import { page, userEvent } from 'vitest/browser';
import { listenToScreen } from '../../lib/test/screen-reader';
import { afterEach, expect, test, vi } from 'vitest';
import { render } from 'vitest-browser-svelte';
import Settings from './+page.svelte';

afterEach(() => {
  vi.restoreAllMocks();
  localStorage.clear();
  document.documentElement.style.removeProperty('font-size');
});

function blockStorage() {
  vi.spyOn(window, 'localStorage', 'get').mockImplementation(() => {
    throw new DOMException('Access denied', 'SecurityError');
  });
}

test('the default language is selected when storage is blocked', async () => {
  blockStorage();
  const screen = await render(Settings);

  await expect
    .element(screen.getByRole('button', { name: 'Default' }))
    .toHaveAttribute('aria-pressed', 'true');
});

test('the default language is selected when the saved one is not supported', async () => {
  localStorage.setItem('language', 'de');
  const screen = await render(Settings);

  await expect
    .element(screen.getByRole('button', { name: 'Default' }))
    .toHaveAttribute('aria-pressed', 'true');
});

test('a screen reader announces every failed attempt to save the language', async () => {
  blockStorage();
  const screen = await render(Settings);
  const english = screen.getByRole('button', { name: 'English' });

  const speech = await listenToScreen(async () => {
    await english.click();
    await english.click();
  });

  expect(
    speech.filter(
      (phrase) => phrase === 'assertive: The language wasn’t saved. Try again.',
    ),
  ).toHaveLength(2);
});

test('a screen reader announces which language is selected', async () => {
  await render(Settings);

  const speech = await listenToScreen(async () => {
    await userEvent.tab();
    await userEvent.tab();
  });

  expect(speech).toContain('button, Default, pressed');
});

test('the language controls fit on a narrow screen with 200% text', async () => {
  await page.viewport(320, 600);
  document.documentElement.style.fontSize = '200%';
  await render(Settings);

  expect(document.documentElement.scrollWidth).toBe(320);
});

test('resizing the window keeps keyboard focus on the same control', async () => {
  await page.viewport(320, 600);
  const screen = await render(Settings);
  await userEvent.tab();
  await userEvent.tab();

  await page.viewport(800, 600);

  await expect
    .element(screen.getByRole('button', { name: 'Default' }))
    .toHaveFocus();
});
