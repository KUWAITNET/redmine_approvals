import { expect, test } from '../helpers/session';
import { Panel } from '../helpers/panel';
import { createTicket, uniqueSubject } from '../helpers/ticket';
import { PROJECT } from '../helpers/users';

test('16. dashboard routes a request through both approvers', async ({ as }) => {
  const sara = await as('sara');
  const subject = uniqueSubject('Dashboard');
  const id = await createTicket(sara, { subject });
  if (process.env.STANDARD === '1') {
    await expect(sara.locator('#approval-switch')).toHaveCount(0);
  }
  await new Panel(sara).ask();
  await new Panel(sara).expectWaiting('Omar Haddad', 0, 2);

  for (const user of ['omar', 'lina'] as const) {
    const page = await as(user);
    await page.goto('/approvals');
    await page.locator('#approval_subject').fill(subject);
    await page.locator('#approval_subject').press('Enter');
    await page.waitForURL(/q=/);
    await page.getByRole('link', { name: subject, exact: true }).click();
    await expect(page).toHaveURL(new RegExp('/issues/' + id + '$'));
    await new Panel(page).approve();
  }

  await sara.goto(`/projects/${PROJECT}/approvals?tab=approved`);
  await expect(sara.getByRole('link', { name: subject, exact: true })).toBeVisible();
});
