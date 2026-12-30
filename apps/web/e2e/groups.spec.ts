import { expect, test } from '@playwright/test';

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
