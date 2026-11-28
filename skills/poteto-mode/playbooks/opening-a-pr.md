### Opening a PR

Run only when the user explicitly asks to open or prepare a pull request. Before committing, pushing, or opening the PR, load **bstack-runtime** and confirm authorization for each action. Opening a PR implies the commit and push for the scoped change, never merge or deploy.

Work from a git worktree off trunk, and keep unrelated work out of it. Never reset or clean a dirty checkout to make room. Rebase into small, landable commits. Run the available diff-cleanup pass, **no-comments**, **technical-writing**, and **unslop** over the diff before commit. A missing optional cleanup skill is a reported gap, not permission to install one.

Title: the repository's convention, else `type(scope): subject`, naming a real symbol when one carries the change. Body: a one-minute briefing under 40 lines with these `##` headings in order, dropping empty ones: `## Why`, `## What changed`, `## Scope`, `## Tradeoffs` (only rejected alternatives a reviewer would otherwise ask about), `## Blast Radius`, `## Verification`. A repository template wins. Link logs and tables instead of pasting them, and never claim a check you did not run.

Stack follow-ups by base branch. Use the host's built-in PR capability when it has one, else the repository's forge CLI. Open ready for review unless the user or repository wants a draft. Re-read the created PR and check its head, base, title, and state before reporting it. Opening a PR does not start a babysit. Tool availability never grants authority.

**Reply:** pull request URL, head and base, commits published, verification, and any remaining risk or follow-up.
