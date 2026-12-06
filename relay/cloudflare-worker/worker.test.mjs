import test from "node:test";
import assert from "node:assert/strict";
import { handleRequest, sanitizeEntry, sanitizePayload, validateDispatchTarget } from "./worker.js";

test("sanitizeEntry clamps bounds, checks class/difficulty allowlists, and strips markdown", () => {
	const out = sanitizeEntry({
		hero_id: "hero_abc123!@#",
		hero_name: "Torvald|`<script>\n",
		cls_id: "invalid_class",
		level: 999,
		highest_floor: -5,
		acts_cleared: 14,
		kills: 999999,
		world_boss_kills: 4,
		difficulty: "godmode",
		duel_wins: 3,
		duel_losses: 1,
		duel_streak: 5,
		duel_best_streak: 2,
		elo: 9999,
	});
	assert.equal(out.hero_id, "hero_abc123");
	assert.equal(out.hero_name, "Torvaldscript");
	assert.equal(out.cls_id, "sorcerer");
	assert.equal(out.level, 200);
	assert.equal(out.highest_floor, 1);
	assert.equal(out.kills, 50000);
	assert.equal(out.difficulty, "normal");
	assert.equal(out.duel_best_streak, 5);
	assert.equal(out.elo, 4000);
});

test("sanitizePayload accepts batch up to 10 entries and rejects bad event_type", () => {
	const bad = sanitizePayload({ event_type: "other", client_payload: {} });
	assert.equal(bad.ok, false);

	const entries = Array.from({ length: 14 }, (_, i) => ({
		hero_id: `hero_${i}`,
		hero_name: `Hero${i}`,
		cls_id: "barbarian",
		level: 10 + i,
	}));
	const good = sanitizePayload({
		event_type: "ashfall-ranking-update",
		client_payload: { game_version: "2.1.0", entries },
	});
	assert.equal(good.ok, true);
	assert.equal(good.count, 10);
});

test("validateDispatchTarget blocks non-allowlisted repos", () => {
	assert.equal(validateDispatchTarget({ GITHUB_REPO: "dcquijano/ashfall-3d-story", ALLOWED_REPOS: "dcquijano/ashfall-3d-story" }).ok, true);
	assert.equal(validateDispatchTarget({ GITHUB_REPO: "evil/repo", ALLOWED_REPOS: "dcquijano/ashfall-3d-story" }).ok, false);
});

test("handleRequest /health reports configuration without exposing secret", async () => {
	const res = await handleRequest(new Request("https://relay.example/health"), {
		GITHUB_REPO: "dcquijano/ashfall-3d-story",
		GITHUB_TOKEN: "fake_test_dispatch_token_123",
	});
	assert.equal(res.status, 200);
	const text = await res.text();
	assert.equal(text.includes("fake_test_dispatch_token_123"), false);
	const body = JSON.parse(text);
	assert.equal(body.configured, true);
	assert.equal(body.repo, "dcquijano/ashfall-3d-story");
});

test("handleRequest returns 503 when GITHUB_TOKEN secret is missing", async () => {
	const req = new Request("https://relay.example/", {
		method: "POST",
		headers: { "Content-Type": "application/json" },
		body: JSON.stringify({
			event_type: "ashfall-ranking-update",
			client_payload: { entry: { hero_id: "h1", hero_name: "Kael", cls_id: "rogue", level: 5 } },
		}),
	});
	const res = await handleRequest(req, { GITHUB_REPO: "dcquijano/ashfall-3d-story" });
	assert.equal(res.status, 503);
});

test("handleRequest forwards validated payload to GitHub dispatches and never leaks token", async () => {
	let seenUrl = "";
	let seenAuth = "";
	let seenBody = null;
	const mockFetch = async (url, init) => {
		seenUrl = url;
		seenAuth = init.headers.Authorization;
		seenBody = JSON.parse(init.body);
		return new Response(null, { status: 204 });
	};
	const req = new Request("https://relay.example/", {
		method: "POST",
		headers: { "Content-Type": "application/json" },
		body: JSON.stringify({
			event_type: "ashfall-ranking-update",
			client_payload: {
				game_version: "2.1.0",
				entry: { hero_id: "h1", hero_name: "iKYOJIN", cls_id: "blood_knight", level: 102 },
			},
		}),
	});
	const res = await handleRequest(req, {
		GITHUB_REPO: "dcquijano/ashfall-3d-story",
		ALLOWED_REPOS: "dcquijano/ashfall-3d-story",
		GITHUB_TOKEN: "secret_pat_123",
	}, mockFetch);

	assert.equal(res.status, 202);
	assert.equal(seenUrl, "https://api.github.com/repos/dcquijano/ashfall-3d-story/dispatches");
	assert.equal(seenAuth, "Bearer secret_pat_123");
	assert.equal(seenBody.event_type, "ashfall-ranking-update");
	assert.equal(seenBody.client_payload.entry.hero_name, "iKYOJIN");
});

test("handleRequest rejects oversized chunked streams with 413", async () => {
	const bigStream = new ReadableStream({
		start(controller) {
			controller.enqueue(new Uint8Array(20 * 1024));
			controller.close();
		},
	});
	const req = new Request("https://relay.example/", {
		method: "POST",
		duplex: "half",
		headers: { "Content-Type": "application/json" },
		body: bigStream,
	});
	const res = await handleRequest(req, {
		GITHUB_REPO: "dcquijano/ashfall-3d-story",
		GITHUB_TOKEN: "fake_test_dispatch_token_123",
	});
	assert.equal(res.status, 413);
});
