import { expect, test } from 'vitest';
import { formatPageTitle } from './page-title';

test('the browser tab names the screen before the app', () => {
  const title = formatPageTitle('Groups');

  expect(title).toBe('Groups · SumShare');
});
