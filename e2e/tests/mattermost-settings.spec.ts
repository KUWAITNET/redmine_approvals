import { test, expect } from '../helpers/session';

test('saving the Mattermost token file keeps the admin and another user signed in', async ({ page, as }) => {
  const member = await as('omar');
  await member.goto('/my/account');

  await page.goto('/login');
  await page.getByLabel('Login').fill('admin');
  await page.getByLabel('Password').fill('admin');
  await page.getByRole('button', { name: 'Login' }).click();
  await expect(page.locator('a[href="/logout"]').first()).toBeAttached();

  const settings = '/settings/plugin/approvals';
  await page.goto(settings);
  const file = page.locator('#settings_mattermost_token_file');
  const apply = page.locator('form:has(#settings_mattermost_token_file) [type=submit]');
  const previous = await file.inputValue();
  await file.fill('a'.repeat(26));
  await apply.click();
  await expect(page.locator('#settings_mattermost_token_file:invalid')).toBeVisible();

  // Bypass browser validation to exercise the server guard with a real session.
  await file.evaluate((input: HTMLInputElement) => input.form!.submit());
  await expect(page.locator('#flash_error')).toContainText('server file path');
  await expect(file).toHaveValue(previous);

  await page.locator('#settings_mattermost_url').fill('https://mattermost.example.com');
  await file.fill('/etc/redmine/mattermost-bot-token');
  const saved = page.waitForResponse(response =>
    response.request().method() === 'POST' && new URL(response.url()).pathname === settings
  );
  await apply.click();
  expect((await saved).status()).toBe(302);
  await expect(page.locator('#flash_notice')).toBeVisible();
  await page.reload();
  await expect(file).toHaveValue('/etc/redmine/mattermost-bot-token');

  await member.reload();
  await expect(member).toHaveURL(/\/my\/account$/);
  await expect(member.locator('a[href="/logout"]').first()).toBeAttached();
});
