# Global instructions

## GitHub

- Never reference an issue, pull request or discussion in another repository in anything posted to GitHub: pull request and issue bodies, comments, review comments and commit messages.
  Both `owner/repo#123` and a full URL make GitHub add a "mentioned this" entry to that page, visible to its author and everyone watching it.
  If one has to be named, put it in a code span (`` `owner/repo#123` ``), which GitHub does not link.
  References within the same repository (`#123`), or to another repository with the same owner, are fine when they help.

## Code comments

- Keep a comment to one short line, and skip it when the code already makes the intent clear.
- Comment why, not what. Background, alternatives and verification notes belong in the commit message or PR body.
