import { expect, test, type Page } from '@playwright/test';
import russian from '../messages/ru.json' with { type: 'json' };

test('a language choice reloads settings, survives reopening and can return to the default', async ({
  page,
  context,
}) => {
  await page.goto('/');
  await page.getByRole('link', { name: 'App settings' }).press('Enter');

  await expect(page.getByRole('button', { name: 'Default' })).toHaveAttribute(
    'aria-pressed',
    'true',
  );

  await Promise.all([
    page.waitForEvent('load'),
    page.getByRole('button', { name: russian.languageName }).press('Space'),
  ]);

  await expect(page.locator('html')).toHaveAttribute('lang', 'ru');
  await expect(
    page.getByRole('button', { name: russian.languageName }),
  ).toHaveAttribute('aria-pressed', 'true');

  await page.goBack();

  await expect(page).toHaveURL('/');
  await expect(page.locator('html')).toHaveAttribute('lang', 'ru');

  await page.close();
  const reopenedPage = await context.newPage();
  await reopenedPage.goto('/');

  await expect(reopenedPage.locator('html')).toHaveAttribute('lang', 'ru');

  await reopenedPage.getByRole('link', { name: russian.appSettings }).click();
  await reopenedPage
    .getByRole('button', { name: russian.defaultLanguage })
    .click();

  await expect(reopenedPage.locator('html')).toHaveAttribute('lang', 'en');
  await expect(
    reopenedPage.getByRole('button', { name: 'Default' }),
  ).toHaveAttribute('aria-pressed', 'true');
});

test('a language can be saved after a failed attempt', async ({ page }) => {
  await page.goto('/settings');
  const english = page.getByRole('button', { name: 'English' });
  await english.waitFor();
  await page.evaluate(() => {
    const originalSetItem = Storage.prototype.setItem;
    Storage.prototype.setItem = () => {
      Storage.prototype.setItem = originalSetItem;
      throw new DOMException('Storage full', 'QuotaExceededError');
    };
  });
  await english.click();

  await expect(page.getByRole('alert')).toBeVisible();

  await Promise.all([page.waitForEvent('load'), english.click()]);

  await expect(english).toHaveAttribute('aria-pressed', 'true');
  await expect(page.getByRole('alert')).toHaveCount(0);
});

const waysToLeave = [
  {
    name: 'the Back arrow',
    leave: (page: Page) => page.getByRole('button', { name: 'Back' }).click(),
  },
  {
    name: 'Escape',
    leave: (page: Page) =>
      page.getByRole('button', { name: 'English' }).press('Escape'),
  },
];

for (const { name, leave } of waysToLeave) {
  test(`${name} goes back a step from settings`, async ({ page }) => {
    await page.goto('/groups/road-trip');
    await page.goto('/');
    await page.getByRole('link', { name: 'App settings' }).click();
    await leave(page);

    await expect(page).toHaveURL('/');

    await page.goBack();

    await expect(page).toHaveURL('/groups/road-trip');
  });

  test(`${name} replaces settings with Groups if settings was opened directly`, async ({
    page,
  }) => {
    await page.goto('/settings');
    await leave(page);

    await expect(page).toHaveURL('/');
    await expect(page.getByRole('heading', { name: 'Groups' })).toBeVisible();
    expect(await page.evaluate(() => navigation.canGoBack)).toBe(false);
  });
}
