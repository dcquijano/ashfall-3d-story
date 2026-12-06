# Ashfall 3D — Built-In GitHub Rankings Relay (Cloudflare Worker)

Lets **every Ashfall 3D player** sync their hero & Deathmatch Elo live to GitHub Actions (`RANKINGS.md` / `rankings/leaderboard.json`) **without pasting any GitHub token in the game**.

Your GitHub Personal Access Token lives encrypted inside Cloudflare Workers (`GITHUB_TOKEN` secret) and is never committed to Git or bundled into the game.

## 1. Deploy to Cloudflare Workers (Free Tier)

From this directory (`relay/cloudflare-worker`):

```bash
npx wrangler login
npx wrangler deploy
```

Note the printed URL (for example `https://ashfall-rankings-relay.<your-subdomain>.workers.dev`).

## 2. Store a Fresh GitHub Token as a Cloudflare Secret

> Create a fresh token with `repo` (or fine-grained `Actions: Read/Write` + `Contents: Read/Write` on `dcquijano/ashfall-3d-story`) and revoke any previously shared token.

```bash
npx wrangler secret put GITHUB_TOKEN
```

Verify health in your browser or terminal:
`https://ashfall-rankings-relay.<your-subdomain>.workers.dev/health` -> `"configured": true`.

## 3. Bake the Public Relay URL into the Game

Set `BUILTIN_RELAY_URL` in `scripts/rankings.gd` to your deployed `workers.dev` URL (safe to commit to GitHub — it contains **zero secrets**), or paste it once into **`Cloudflare Relay URL`** under **`[O]` → Save Data & GitHub Rankings**.

## Run Contract Tests Locally

```bash
npm test
```
