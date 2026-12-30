# Changelog

## 2.2.1 — KUWAITNET

- Reject Mattermost bot tokens pasted into **Token file path** in the browser and on the server. Rejected submissions leave existing settings unchanged.
- Filter the field from Rails request parameter logs and hide previously saved tokens on the settings page.
- If you previously pasted a token, revoke it in Mattermost, put its replacement in a file readable by Redmine and save the file path in Approvals settings.

## 2.2.0 — KUWAITNET

- Add optional Approve and Reject buttons to Mattermost requests and reminders.
- Choose a personal reminder interval from hourly to weekly in My approvals. Reminders are off by default.
- Run the plugin migration and schedule `approvals:reminders` to deliver reminders. To enable Mattermost decisions, configure an HTTPS Redmine address reachable from Mattermost and select **Allow decisions in Mattermost** in the plugin settings.

## 2.1.0 — KUWAITNET

- Request approval on new tickets through Redmine hooks in the standard installation.
- Show the latest visible approval notes immediately after each action.
- Save private dashboard filters, layouts and sorting. Reuse a layout on My page.
- Run the plugin migration to create the activity links and saved views tables. Existing journal notes remain in Redmine history.

## 2.0.1 — KUWAITNET

- Separate status decisions from the Rails validator and optional form input.
- Enforce approval locks when automatic duplicate closure skips validation.

## 2.0.0 — KUWAITNET

- Move configuration and approval lists to plugin-owned pages.
- Keep ticket history rendering in Redmine and scope inline updates to the approval widget.
- Add JSON actions. Make native form fields and issue query integration independently opt-in.
- Retain the 1.0 schema, roles, project configuration and round semantics.

## 1.0.0 (2026-12-01)

First public release. Used in production at Ottu before release.

- Approval rounds on tickets: ask one or more people, approve in one click, reject with a reason, ask again. One at a time (in list order) or all at once, per project.
- The approver list can be edited while a round runs: swap, add, remove, reorder (drag and drop).
- Status locks: a ticket cannot move into a locked status until its approval is complete (covers forms, bulk edit, context menu and the REST API). Optional status move and assignee on the final approval.
- Every action is written to the ticket history.
- Notices by email and, optionally, Mattermost direct message from a bot. The bot token stays in a file on the server, optionally pinned to the Mattermost address.
- "Waiting for approval from" filter, "Approval" column, My page block and a "My approvals (n)" top-bar link.
- Redmine 6.1 and 7.0.
