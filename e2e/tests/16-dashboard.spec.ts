import { expect, test } from '../helpers/session';
import { Panel } from '../helpers/panel';
import { createTicket, uniqueSubject } from '../helpers/ticket';
import { PROJECT } from '../helpers/users';

test('16. dashboard routes a request through both approvers', async ({ as }) => {
  const sara = await as('sara');
  const subject = uniqueSubject('Dashboard');
  const id = await createTicket(sara, { subject, needsApproval: true });
  if (process.env.STANDARD === '1') {
    await expect(sara.locator('#approval-switch')).toHaveCount(0);
  }
  await expect(sara.locator('.approval-activity')).toContainText('Approval requested');
  await new Panel(sara).expectWaiting('Omar Haddad', 0, 2);

  for (const user of ['omar', 'lina'] as const) {
    const page = await as(user);
    await page.goto('/approvals');
    await page.locator('#approval_subject').fill(subject);
    await page.locator('#approval_subject').press('Enter');
    await page.waitForURL(/q=/);
    await page.getByRole('link', { name: subject, exact: true }).click();
    await expect(page).toHaveURL(new RegExp('/issues/' + id + '$'));
    await new Panel(page).approve({ note: 'Checked on staging' });
    await expect(page.locator('.approval-activity li').first()).toContainText('Checked on staging');
    await expect(page.locator('.approval-activity li').first()).toBeVisible();
  }

  await sara.goto(`/projects/${PROJECT}/approvals?tab=approved`);
  await expect(sara.getByRole('link', { name: subject, exact: true })).toBeVisible();
});

test('16. dashboard saves a private layout and restores its filters', async ({ as }) => {
  const page = await as('sara');
  await page.goto('/approvals?tab=requested');
  await page.locator('#approval_subject').fill('Review search');
  await page.locator('#approval_sort').selectOption('issue_desc');
  await page.locator('#approval-search summary').click();
  await page.locator('#approval_col_mode').check();
  await page.locator('#approval-search input[type=submit]').click();
  await page.getByText('Save view', { exact: true }).click();
  const name = uniqueSubject('Review view');
  await page.locator('#approval_view_name').fill(name);
  await page.locator('#preferred').check();
  await page.locator('form[action="/approvals/views"] input[type=submit]').click();
  await expect(page.getByRole('link', { name, exact: true })).toBeVisible();
  await page.goto('/approvals');
  await page.getByRole('link', { name, exact: true }).click();
  await expect(page.locator('#approval_subject')).toHaveValue('Review search');
  await expect(page.locator('#approval_sort')).toHaveValue('issue_desc');
  await expect(page.locator('#approval_col_mode')).toBeChecked();
});
