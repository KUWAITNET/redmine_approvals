---
paths:
  - "init.rb"
  - "app/**"
  - "lib/**"
  - "config/**"
  - "assets/**"
---

# Plugin code

- Must run on Redmine 6.1 (Rails 7.2) and 7.0 (Rails 8.1). No Redmine 7-only APIs (e.g. native webhooks).
- Every action that changes a round goes through `Approvals::Flow` and writes a journal note; notices are sent after the commit (`emit`, then `notify!`).
- Keep the form and query adapters opt-in. Use plugin-owned routes and view hooks. Never override core files.
- Log lines start with `approvals:` and are lowercase. User-facing text goes in `config/locales/en.yml`.
