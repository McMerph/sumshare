import { expect, test } from 'vitest';
import { pageTitle } from './page-title';

test('the browser tab names the screen before the app', () => {
  const title = pageTitle('Groups');

  expect(title).toBe('Groups · SumShare');
});
