import { expect, test } from '@playwright/test';
import russian from '../messages/ru.json' with { type: 'json' };

test('Groups opens at the start address and survives a reload at a group address', async ({
  page,
}) => {
  const groupsHeading = page.getByRole('heading', { name: 'Groups', level: 1 });
  await page.goto('/');
  await groupsHeading.waitFor();
  await page.goto('/groups/road-trip');
  await groupsHeading.waitFor();
  await page.reload();

  await expect(groupsHeading).toBeVisible();
  await expect(page).toHaveURL('/groups/road-trip');
});

test.describe('language selection', () => {
  test.use({ locale: 'ru-RU' });

  test('Groups opens in the preferred language before the first heading appears', async ({
    page,
  }) => {
    await page.addInitScript(() => {
      const observer = new MutationObserver(() => {
        const heading = document.querySelector('h1');
        if (heading?.textContent) {
          document.documentElement.dataset.firstHeading = heading.textContent;
          observer.disconnect();
        }
      });
      observer.observe(document, {
        subtree: true,
        childList: true,
        characterData: true,
      });
    });
    await page.goto('/');

    await expect(page.locator('html')).toHaveAttribute(
      'data-first-heading',
      russian.groups,
    );
    await expect(page.locator('html')).toHaveAttribute('lang', 'ru');
  });
});
