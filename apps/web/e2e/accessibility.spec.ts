import { expect, test } from '@playwright/test';
import { checkAccessibility } from './accessibility';

for (const scheme of ['light', 'dark'] as const) {
  test(`Groups, settings and a failed save are accessible in ${scheme} mode`, async ({
    page,
  }) => {
    await page.emulateMedia({ colorScheme: scheme });
    await page.goto('/');
    await page.getByRole('heading', { name: 'Groups' }).waitFor();

    await expect(page.locator('html')).toHaveCSS(
      'background-color',
      scheme === 'light' ? 'rgb(255, 255, 255)' : 'rgb(13, 42, 43)',
    );
    await checkAccessibility(page);

    await page.getByRole('link', { name: 'App settings' }).click();
    await page.getByRole('heading', { name: 'App settings' }).waitFor();

    await checkAccessibility(page);

    await page.evaluate(() => {
      Storage.prototype.setItem = () => {
        throw new DOMException('Storage full', 'QuotaExceededError');
      };
    });
    await page.getByRole('button', { name: 'English' }).click();

    await expect(page.getByRole('alert')).toBeVisible();
    await checkAccessibility(page);
  });
}
