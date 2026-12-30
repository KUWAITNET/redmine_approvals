# Approvals for Redmine

[![CI](https://github.com/KUWAITNET/redmine_approvals/actions/workflows/ci.yml/badge.svg)](https://github.com/KUWAITNET/redmine_approvals/actions/workflows/ci.yml)

KUWAITNET maintains this independent MIT-licensed edition of [Redmine Approvals](https://github.com/ottuco/redmine_approvals/tree/3e888d1476db48a9a8fa09f710691f05881626ec). It uses the original plugin ID and keeps the original approval tables. Install only one edition at a time.

[Install](#install) · [Set up](#set-up) · [Upgrade](#upgrade) · [Uninstall](#uninstall)

## What it does

A ticket can need approval from one or more people. Approving or rejecting takes one or two clicks in a panel on the ticket page, without a page reload. Every decision is written to the ticket history. A ticket cannot move into a locked status until its approval is complete. Approvers are told by email and Mattermost DM.

It adds to the existing trackers and workflows; it changes none of them. Projects without the "Approvals" module see no change.

## Rules

**Module per project.** "Approvals" is a project module. Subprojects use the settings of the nearest ancestor that has settings, unless they have their own.

**Project settings** (project menu → Approval settings; needs `manage_approvals`). They apply to every tracker in the project.

| Setting | Meaning |
|---|---|
| Switch on by default | "Needs approval" starts on for new tickets |
| Default approvers | Pre-filled in the picker, editable per ticket |
| Locked statuses | Statuses a ticket cannot move into while its approval is not approved |
| On full approval, move to | Optional status set by the final approval (only if the workflow lets the approving user make that move; otherwise skipped and noted on the ticket) |
| Approval order | "One at a time (in list order)" (default) or "All at once (everyone is asked together)". A round copies it when it starts, so changing it does not change a running round |

**Request approval.** Select **Needs approval** on a new ticket or choose **Ask for approval** below an existing ticket. Confirm the approvers and submit. Decisions update the panel immediately. Choose **Refresh ticket and notes** to see Redmine's latest notes, status and assignee. Save any open edits before refreshing.

**Rounds and approvers.**
- A request is a *round* (`pending`, `approved`, `rejected`, `cancelled`). Each approver is a row (`pending`, `approved`, `rejected`, `replaced`).
- Who can be picked: active project members whose role has `view_approvals` (it opens the panel and every action) and who can see the ticket (private tickets, "own issues" roles). Anyone else is dropped from the list.
- The assignee doesn't matter; anyone in the list can approve any time. Only the person's own pending row counts: not whose turn it is, and not who the ticket is assigned to.
- One at a time: "Waiting on" is the first pending approver by position; only that person is notified.
- All at once: every pending approver is asked (email and DM) when the round starts and is waited on; the panel, the lock message and the list column name all of them ("Waiting on Omar, Lina"). Approving in between notifies nobody; the round completes when the last has approved. A swap notifies the new approver; "Ask again" and an added approver notify the new pending people.
- If the requester is in the list, their row is approved when the round starts, and the history says so ("Approved by Sara as requester (1 of 3)").
- Approve opens an inline box: "Next approver" (one at a time only; pre-filled with the next pending person; a pending person is moved up, a new person is added right after the decided rows, and is the one then waited on and notified), "Assign to" (final approval only), and an optional note. All at once has no "Next approver"; the final approval offers an optional "Add approver" instead (a new person, who is then asked). With nobody left pending, the round completes.
- Reject needs a reason. The round becomes `rejected` and the requester is notified. "Ask again" starts round n+1 with the same approvers (editable); old rounds stay in history.
- Swap: the requester or any approver replaces a pending approver with someone else (people on leave). Done by hand.
- Add approver: the requester or any approver adds someone to a waiting round. All at once, the new person is asked now; one at a time, they go last and are asked when their turn comes. The requester adding themself is approved on the spot, as above; when an approver adds the requester (or swaps them in), the requester gets a normal pending row and approves with the button.
- Order: the approver picker's tags can be dragged (or moved with the left/right arrow keys) before a round starts; the list order is the asking order one at a time.
- Change order (one at a time, at least two people still waiting): the requester, any approver of the round (not replaced) or someone with `manage_approvals` drags the people still waiting into a new order and saves. People who already approved stay first. If the first person waiting changes, they are notified; "Order changed: A → B" goes into the history. Refused if the people waiting changed since the box was drawn. All at once has no order to change.
- Remove approver (the x on the chip of a person still waiting): the requester or someone with `manage_approvals` takes one person out of a waiting round, without cancelling it. Their row becomes `replaced` with nobody in its place, so they leave the count and their "My approvals" list; they can be added again. The last person waiting cannot be removed (that would approve the round by itself): cancel instead. If they are waited on at that moment they are told; one at a time, the person whose turn it becomes is asked.
- Cancel: cancels the active round. Only the requester or someone with `manage_approvals`. Whoever is waited on at that moment is told.
- The assignee is never changed, except by the optional "Assign to" on the final approval.

**Locks.** A ticket whose latest round is `pending` or `rejected` cannot change into a locked status. This is an Issue validation, so it covers the ticket page, bulk edit, the Agile board, context menus and the REST API. Message: "Needs approval first: waiting on <name>" (all at once: every pending name, separated by commas). A ticket already in a locked status when a round starts stays there. Switching approval on in the same save that moves the ticket into a locked status is refused too, for new tickets as well. The same policy runs before saving because Redmine uses `update_attribute` to close duplicates. The original issue can close while a protected duplicate stays open. Writes that skip both validation and callbacks (`update_columns`, `update_all` or direct SQL) remain outside this protection.

**Ticket history.** Each action adds a journal note ("Approval requested from ...", "Approved by ... as requester (1 of 3)", "Approved by ... (2 of 3)", "Added ... as approver", "Order changed: ... → ...", "Rejected by ...: reason", "Swapped ... to ...", "Removed ... as approver", "Approval cancelled"). Redmine's normal "issue updated" mail (watchers, assignee) goes out for the outcomes (rejected, cancelled, final approval) and not for the steps our own targeted mails already cover ("Approval requested", intermediate "Approved by", "Swapped", "Removed"), so creating a ticket with the switch on sends no extra "updated" mail.

**Dashboard.** My approvals opens `/approvals` with open tickets waiting for you in active projects. The menu count and My page block use the same query. The project menu opens `/projects/:project_id/approvals` with all pending requests for that project. Search by subject or choose a tab to see your requests, a specific state or all historical rounds. Only visible tickets in projects with approval access are included.

**Activity.** Recent approval activity shows the ten latest linked approval notes the viewer can see. Taking an action on the ticket refreshes this list immediately. Reload to see other users’ actions. Earlier releases did not record journal links, so older notes stay in Redmine’s history. Changes to journal visibility, edits and deletions apply on the next read.

**Saved views.** Choose a tab, search by subject, select a sort order and choose columns. Click **Apply**, then **Save view**. Reuse a name to replace a view. Select a saved view to delete it. Views are private to each user and scoped to the current project or the global dashboard. The subject always links back to the ticket. On the global dashboard, **Use this layout on My page** applies only the columns and sort order to the waiting list.

## Integrations

The standard install uses Redmine view hooks, plugin menus and permissions. It registers a single adapter for Issue validation and a pre-save check, plus a dependent association to clean up rounds on ticket deletion. New-ticket requests use Redmine creation hooks. Native edit fields and issue queries remain opt-in. The plugin leaves project settings helpers and core templates alone. No core migration, workflow edit or additional gem is needed.

Optional compatibility features are independent. Set the desired environment variables on every Redmine process and restart. Both default to off.

| Variable | Effect |
|---|---|
| `APPROVALS_ISSUE_FORM=1` | Adds the Needs approval switch to the edit form and accepts `approval_requested` and `approval_approver_ids` in issue API writes. A stale browser edit cannot cancel a newer round. |
| `APPROVALS_ISSUE_QUERY=1` | Extends IssueQuery with the Approval column and Waiting for approval from filter, including saved queries and exports. |

**Approval API.** Enable Redmine REST access. Authenticate as the acting user with the normal Redmine API key header. Send JSON by POST to the following paths. The same issue visibility, project permissions and round rules apply as in the panel.

| Path under `/issues/:id/approvals` | Body |
|---|---|
| `.json` | `{"approver_ids":[3,4]}` |
| `/approve.json` | Optional `note`, `next_id`, `assign_to_id` |
| `/reject.json` | Required `reason` |
| `/ask_again.json` | `approver_ids` |
| `/add.json`, `/remove.json` | `person_id` |
| `/swap.json` | `old_id`, `new_id` |
| `/reorder.json` | `order` array of pending user IDs |
| `/cancel.json` | `{}` |

Success returns an `approval` object with ID, issue ID, round number, state and mode. Invalid actions return 422 and stale updates can return 409.

## Permissions (module "Approvals")

| Permission | Allows |
|---|---|
| `view_approvals` | See the panel, the dashboard, any enabled list extensions, the My page block and the "My approvals" top-bar link |
| `request_approvals` | Request approval, ask again, cancel own round, remove an approver from own round |
| `manage_approvals` | Approval settings without `edit_project`; cancel any round, remove an approver from any round |

Approve and Reject need no permission: only the approver themself can approve or reject their own row. Swap and Add approver are allowed for the requester and the round's approvers; Change order also for `manage_approvals`. Remove approver follows Cancel, not Swap: an approver cannot remove another, since that lowers the number of approvals needed.

**Roles get none of these automatically.** After enabling the module on a project, grant the permissions to the roles in Administration, Roles and permissions (normally `view_approvals` wherever "View issues" is on, `request_approvals` for people who raise tickets, `manage_approvals` for project managers). Without `view_approvals` a role sees nothing.

## Notifications

| Event | Recipients | Email | Mattermost DM |
|---|---|---|---|
| Round started, or it is your turn | One at a time: the approver waited on. All at once: every pending approver | yes | yes |
| Approved (not last) | One at a time: the next approver waited on. All at once: nobody | yes | yes |
| Fully approved | Requester and assignee | yes | yes |
| Rejected | Requester | yes | yes |
| Swapped in | The new approver | yes | yes |
| Order changed | The new first person waiting, when it changed | yes | yes |
| Added | The new approver, once they are waited on (all at once: at once; one at a time: on their turn) | yes | yes |
| Removed | The removed person, if they are waited on at that moment ("No longer needs your approval"); one at a time, also the new first person waiting ("Approval needed") | yes | yes |
| Cancelled | Whoever is waited on at that moment ("Approval cancelled"): one at a time the first person waiting, all at once every pending approver | yes | yes |

- Known gap: "asked" is not stored, so Removed and Cancelled go by who is waited on now. One at a time, a person who got "Approval needed" and is no longer first in line (swapped in at a later position, or moved down by Change order) is not told when they are removed or the round is cancelled.
- A cancel also sends Redmine's own "issue updated" mail, so an approver who watches the ticket or is its assignee gets both.
- Email uses Redmine's mail settings (a Mailer subclass). The outcome journals also trigger Redmine's own "issue updated" mail (see Ticket history).
- Approvers are not added as watchers, and Redmine 7's native webhooks are not used (the plugin must also run on 6.1).

### Personal reminders

In **My approvals → Approval reminders**, choose Off (default), every 1, 2, 4, 6, 8 or 12 hours, daily, every 2 or 3 days, or weekly. This applies across projects. The first reminder is due one interval after opting in, changing frequency, or receiving a new turn, whichever happened last. Reminders use email and configured Mattermost DMs. They stop when the ticket no longer needs your decision or you lose access. Disabling reminders leaves ordinary notifications on.

After migrating, schedule this command from the Redmine directory as the Redmine user, for example every 15 minutes using cron:

    RAILS_ENV=production bundle exec rake approvals:reminders

Delivery is attempted on the first scheduled run at or after the interval. For example, with checks every quarter hour, a turn starting at 09:07 with hourly reminders is first due at 10:07 and gets its first reminder at 10:15. Missed intervals do not generate a backlog. A failed delivery waits until the next interval.

### Mattermost

- Optional. DMs come from a Mattermost bot account. Each person is found by their Redmine email, so every user needs the same email in Mattermost.
- The server address and the path of the token file are set on the plugin settings page (see Set up). The bot's access token is a secret: it lives only in that file, never in the database, the repo or the logs. The file is read when a DM is sent, so swapping the bot means replacing the file, with no restart.
- The token file holds the token on its first line and, recommended, the server address on a second line. With the second line, the token is only ever sent to that address: someone who can change the plugin settings (any Redmine admin) cannot point the address at their own host to collect the token. A mismatch turns DMs off and logs `approvals: mattermost token file is for another server than the address setting`. The second line must match the setting exactly (a trailing `/` is ignored, letter case is not), and a file with more than two non-empty lines is refused as not a token. Without the second line, a warning `approvals: mattermost token file has no server line` is logged once a day.
- DMs are off, and email still goes out, when the address is empty or not `https://` (plain http only for this machine), or the file is missing, not a plain file, larger than 200 bytes, or does not hold a Mattermost token (26 lowercase letters and digits). The last check keeps the settings page from being used to send some other server file to another host; it is logged as `approvals: mattermost token file is not a token`, without the content.
- The address may include a path (`https://example.com/mattermost`).
- A standard DM is four API calls: the user by email, the bot itself (both cached for a day), the bot-to-person DM channel, then the post. A user with no Mattermost account (404) is skipped and logged as `approvals: mattermost no mattermost user for user <id>`.
- DMs are sent by a background job (`ApprovalsMattermostJob`, Redmine's default in-process queue), so a slow or dead Mattermost never holds up a page. The job receives the user ID, text and optional approver row ID. Job arguments stay out of the log. Interactive messages refresh the account lookup on delivery and again on each action.
- A failed delivery is logged and never blocks the approval: `approvals: mattermost <step> http <code>` for a bad answer (step is `user`, `me`, `direct` or `post`), `approvals: mattermost delivery failed (Class: message)` otherwise, with the token blanked out.

#### How the Mattermost buttons work

When enabled, the bot sends [interactive messages](https://docs.mattermost.com/developers/integrate/plugins/interactive-messages) to the current approver in sequential mode or each pending approver in parallel mode. Each button carries its own encrypted, authenticated action token in the integration context. It expires after seven days. The bot access token stays on the Redmine server.

Clicking a button makes the Mattermost server POST JSON to Redmine at `/approvals/mattermost`. The user does not need a browser session. Redmine verifies the action token, configured server, DM channel, Mattermost user ID, matching email and current Redmine access. It checks the expected approver row again under a lock on the latest round before recording a decision.

- **Approve** records the user's approval immediately, keeps the order and assignee, and writes to ticket history. The response asks Mattermost to replace the clicked message with the ticket URL and “Approved”. This confirms the individual decision. Other approvals may still be pending.
- **Reject** uses the click's trigger ID to open a [Mattermost dialog](https://docs.mattermost.com/developers/integrate/plugins/interactive-dialogs) via `/api/v4/actions/dialogs/open`. Submitting the required reason sends another POST to the same Redmine endpoint with a separate token valid for ten minutes. Redmine repeats the checks, rejects the round, journals the reason and notifies the requester. Closing the dialog leaves the request pending.
- The original rejection message and other reminder messages can still show buttons. Redmine refuses stale or unauthorized actions with HTTP 403. Open the ticket link to see the current state.

## Install

Needs Redmine 6.1 or newer. No extra gems.

1. Put the plugin in `plugins/approvals` in the Redmine directory (the folder name must be `approvals`), owned by the user Redmine runs as:

       cd /path/to/redmine/plugins
       git clone --branch v2.2.1 https://github.com/KUWAITNET/redmine_approvals.git approvals

   For an existing installation, fetch tags and check out `v2.2.1` before migrating.

2. Create the tables (as that user, in the Redmine directory):

       RAILS_ENV=production bundle exec rake redmine:plugins:migrate NAME=approvals

3. Restart Redmine. The plugin's assets are built at the first start, which takes a few seconds longer.
4. Check Administration > Plugins lists "Approvals 2.2.1".

Nothing changes for users until the module is enabled on a project.

## Set up

1. **Email.** Notices use Redmine's own mail settings (`config/configuration.yml`); check Administration > Settings > Email notifications > "Send a test email".
2. **Mattermost (optional).**
   1. In Mattermost (System Console > Integrations > Bot Accounts), create a bot and copy its access token. The bot looks people up by email, so it must be allowed to see emails: either System Console > Site Configuration > Users and Teams > "Show Email Address" is on, or the bot has a role that can read user emails. Without it every lookup fails and the log says `no mattermost user for user <id>`.
   2. Put the token, and on a second line the server address, in a file on the Redmine server, readable by Redmine and nobody else, for example:

          install -d -m 755 /etc/redmine
          umask 027 && cat > /etc/redmine/mattermost-bot-token     # line 1 the token, line 2 https://mattermost.example.com, then Ctrl-D
          chown root:<redmine group> /etc/redmine/mattermost-bot-token && chmod 640 /etc/redmine/mattermost-bot-token

   3. Administration > Plugins > Approvals > Configure: set "Mattermost address" (the same address as in the file) and "Token file path" (the path above). No restart needed.
   4. Make sure every Redmine user has the same email in Mattermost.
   5. Optional: set Redmine’s host name and protocol to its public HTTPS address. Allow your trusted Mattermost server to POST JSON to `/approvals/mattermost` under that address. Enable **Allow decisions in Mattermost** on the plugin settings page. Leave this off for notification-only DMs. Protect callback bodies from access logs and only use a trusted Mattermost server.
   6. New requests and reminders for the current approver include **Approve** and **Reject**. Approval keeps the existing order and assignee. Rejection opens a required reason dialog. Both record the decision in Redmine as that approver. Buttons expire after seven days and the dialog after ten minutes. Old buttons cannot decide another round. Use the ticket link for more options or expired actions.
3. **Roles.** Administration > Roles and permissions, section "Approvals": give `view_approvals` wherever "View issues" is on, `request_approvals` to people who raise tickets, `manage_approvals` to project managers (see Permissions). Roles get none of these automatically.
4. **Projects.** Per project: Settings > Modules, tick "Approvals"; then open **Approval settings** in the project menu: default approvers, locked statuses, optional status on full approval, approval order (see Rules). Subprojects use the nearest ancestor's settings unless they have their own.
5. **Try it.** On a ticket, "Ask for approval" (under the ticket details), pick yourself and one colleague; check the colleague gets the email and DM, approves, and the ticket history shows both steps. If no DM arrives, look for `approvals: mattermost` in `log/production.log`.

### If saving Mattermost settings returns 422

Enter only the server path in **Token file path**. The form rejects a 26-character Mattermost token in this field. If you pasted a bot token into the form, revoke it and put its replacement in the file. Redmine saves the form fields as plugin settings. Saving does not test the bot credentials.

Check the Redmine log for `ActionController::InvalidAuthenticityToken` on `POST /settings/plugin/approvals`. If present, sign in again and reopen the settings page before retrying. If other users also lost their sessions, check whether a deployment changed the [Redmine session secret](https://www.redmine.org/projects/redmine/wiki/RedmineInstall#Step-5-Session-store-secret-generation). All web instances must use the same persistent secret. Regenerating it invalidates existing sessions.

## Upgrade

Back up the database and plugin folder. Stop Redmine and move the old folder outside `plugins/`. Install the KUWAITNET copy at `plugins/approvals`, run the plugin migration command and restart. Version 2.1 adds two plugin tables for journal links and saved views. Run the migration even when upgrading from 2.0. Do **not** roll back the old migration during replacement.

Before upgrading from 1.0, check saved queries, API clients and project defaults. Enable the corresponding compatibility features if you rely on the original edit fields or list filters. Verify a pending request, a blocked transition and a completed round on staging. To roll back, restore the previous plugin directory and restart.

## Uninstall

Disable the module on each project to remove the panel and locks. To retain data, stop Redmine, move the plugin directory outside `plugins/` and restart. Existing journal notes remain.

For permanent removal only, back up first. While the plugin is still installed and the web processes are stopped, run `RAILS_ENV=production bundle exec rake redmine:plugins:migrate NAME=approvals VERSION=0`. This drops all rounds and project settings. Remove the plugin configuration and dedicated token file if present, move the plugin folder out and restart.

## Development

The scripts prefer Kiri on macOS and use Docker in CI. The scripts download a stock Redmine release (checksum-verified), add this plugin and use SQLite.

    bin/test 6.1        # Redmine 6.1 (default)
    bin/test 7.0        # Redmine 7.0
    bin/test 6.1 TEST=integration/approval_lock_test.rb
    bin/test 6.1 SERVER=1   # serve Redmine's fixtures with the plugin on http://localhost:3000 (admin / admin)
    bin/test 6.1 SERVER=1 SEED=e2e   # the same plus the demo data below: sign in as sara, omar, lina... to try it by hand

The full suite runs with both compatibility features enabled, then exercises the dashboard, permissions and API in standard mode. Production boot checks require the validator and verify that neither optional extension is active. For a standard demo, prefix the server command with `APPROVALS_ISSUE_FORM=0 APPROVALS_ISSUE_QUERY=0`.

### End-to-end tests

Playwright tests of the real screens, one spec per journey; they create their own tickets and do not depend on order.

    bin/e2e 6.1
    bin/e2e 7.0
    bin/e2e 6.1 GREP='3\.' REPEAT=3

`bin/e2e` serves the app with the demo data (`test/e2e_seed.rb`, loaded by `bin/test SERVER=1 SEED=e2e`) on a Docker network, runs `e2e/tests/*.spec.ts` in the Playwright image and exits with its exit code. Report: `e2e/playwright-report/index.html`; traces and screenshots of failures in `e2e/test-results`. `KEEP=1` leaves the seeded app running at http://127.0.0.1:3002 (stop it with `kiri rm -f redmine-approvals-e2e-keep`).

The seed refuses to run unless it is in development on SQLite with `E2E_SEED=1` (set only by `bin/test SEED=e2e`), so it cannot touch a real database. Demo data (fictional): project "Payments Demo" (Approvals on, one at a time, default approvers Omar and Lina, locked Deploy and Closed), project "Engineering Demo" (same, all at once), project "Internal Tools" (module off). Everyone signs in with the test password `demo-pass-123`:

| Login | Person | Role in Payments Demo |
|---|---|---|
| `sara` | Sara Khan | Requester (also project settings) |
| `omar` | Omar Haddad | Approver |
| `lina` | Lina Saleh | Approver |
| `karim` | Karim Aziz | Developer |
| `nadia` | Nadia Farah | Approver (spare, for swaps) |


## Contributing and security

Issues and pull requests are welcome; please run `bin/test 6.1` and `bin/test 7.0` first. Security problems: see `SECURITY.md`.

## License

MIT, see `LICENSE`.
