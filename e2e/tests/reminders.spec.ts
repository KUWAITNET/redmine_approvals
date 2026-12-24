import { test, expect } from '../helpers/session';

test('approvers can change their own reminders', async ({ as }) => {
  const page = await as('omar');
  await page.goto('/approvals');
  for (const frequency of [
    'Every hour', 'Every 2 hours', 'Every 4 hours', 'Every 6 hours', 'Every 8 hours',
    'Every 12 hours', 'Daily', 'Every 2 days', 'Every 3 days', 'Weekly', 'Off',
  ]) {
    await page.getByText('Approval reminders', { exact: true }).click();
    await page.getByLabel('Remind me').selectOption({ label: frequency });
    await page.locator('form[action="/approvals/reminders"]').getByRole('button', { name: 'Save' }).click();
    await expect(page.locator('#hours option:checked')).toHaveText(frequency);
  }
});
