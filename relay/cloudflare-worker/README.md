# Ashfall 3D — Built-In GitHub Rankings Relay (Cloudflare Worker)

Lets **every Ashfall 3D player** sync their hero & Deathmatch Elo live to GitHub Actions (`RANKINGS.md` / `rankings/leaderboard.json`) **without pasting any GitHub token in the game**.

Your GitHub Personal Access Token lives encrypted inside Cloudflare Workers (`GITHUB_TOKEN` secret) and is never committed to Git or bundled into the game.

Live deployed endpoint: `https://ashfall-rankings-relay.ashfall-3d.workers.dev`

## 1. Deploy / Update on Cloudflare Workers

From this directory (`relay/cloudflare-worker`):

```bash
npx wrangler deploy
```

## 2. Set the Encrypted GitHub Token Secret

> Create a fresh rotated token with `repo` (or fine-grained `Actions: Read/Write` + `Contents: Read/Write` on `dcquijano/ashfall-3d-story`) and revoke any previously shared token. Never paste the token into source files or chat.

```bash
npx wrangler secret put GITHUB_TOKEN
```

Or add `GITHUB_TOKEN` in **Cloudflare Dashboard → Workers & Pages → `ashfall-rankings-relay` → Settings → Variables and Secrets**.

Verify health:
`https://ashfall-rankings-relay.ashfall-3d.workers.dev/health` -> `"configured": true`.

## 3. Built-In Client URL

`BUILTIN_RELAY_URL` in `scripts/rankings.gd` is already configured to `https://ashfall-rankings-relay.ashfall-3d.workers.dev`, so every player syncs automatically without manual token setup.

## Run Contract Tests Locally

```bash
npm test
```
