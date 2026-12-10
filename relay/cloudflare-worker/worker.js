/**
 * Ashfall 3D — Built-In Rankings Cloudflare Worker Relay
 *
 * Holds the GitHub dispatch secret strictly inside Cloudflare (`env.GITHUB_TOKEN`),
 * enforces bounded streaming & strict payload sanitization at the boundary, emits
 * structured JSON logs, and forwards updates to `repository_dispatch`.
 */

const MAX_BODY_BYTES = 16 * 1024;
const UPSTREAM_TIMEOUT_MS = 8000;
const RATE_WINDOW_SECONDS = 60;
const RATE_MAX_REQUESTS = 8;

const VALID_CLASSES = new Set([
	"sorcerer", "rogue", "druid", "warlock", "paladin", "spiritborn",
	"necromancer", "barbarian", "monk", "demon_hunter", "blood_knight", "ronin",
]);
const VALID_DIFFICULTIES = new Set(["easy", "normal", "hard", "hell", "nightmare"]);
const REPO_RE = /^[A-Za-z0-9_.-]{1,100}\/[A-Za-z0-9_.-]{1,100}$/;

function logEvent(level, event, fields = {}) {
	const line = JSON.stringify({ level, event, ts: new Date().toISOString(), ...fields });
	if (level === "error") {
		console.error(line);
	} else {
		console.log(line);
	}
}

function jsonResponse(payload, status = 200, extraHeaders = {}) {
	return new Response(JSON.stringify(payload), {
		status,
		headers: {
			"Content-Type": "application/json; charset=utf-8",
			"Cache-Control": "no-store",
			"Access-Control-Allow-Origin": "*",
			"Access-Control-Allow-Methods": "GET, POST, OPTIONS",
			"Access-Control-Allow-Headers": "Content-Type, User-Agent",
			...extraHeaders,
		},
	});
}

async function readBoundedUtf8(request, maxBytes) {
	const clHeader = request.headers.get("Content-Length");
	if (clHeader !== null) {
		const cl = Number.parseInt(clHeader, 10);
		if (!Number.isNaN(cl) && cl > maxBytes) {
			return { ok: false, status: 413, code: "payload_too_large", message: "Payload exceeds 16 KB limit." };
		}
	}
	if (!request.body) {
		return { ok: true, text: "" };
	}
	const reader = request.body.getReader();
	const chunks = [];
	let total = 0;
	try {
		while (true) {
			const { done, value } = await reader.read();
			if (done) break;
			total += value.byteLength;
			if (total > maxBytes) {
				await reader.cancel().catch(() => {});
				return { ok: false, status: 413, code: "payload_too_large", message: "Payload exceeds 16 KB limit." };
			}
			chunks.push(value);
		}
	} catch {
		return { ok: false, status: 400, code: "invalid_stream", message: "Unable to read request body." };
	}
	const merged = new Uint8Array(total);
	let offset = 0;
	for (const c of chunks) {
		merged.set(c, offset);
		offset += c.byteLength;
	}
	return { ok: true, text: new TextDecoder().decode(merged) };
}

function clampInt(val, lo, hi) {
	const n = Number.parseInt(String(val ?? lo), 10);
	if (Number.isNaN(n)) return lo;
	return Math.max(lo, Math.min(hi, n));
}

function safeName(raw, fallback) {
	const cleaned = String(raw ?? "")
		.replace(/[\r\n\t]+/g, " ")
		.replace(/[|`*_<>\[\]\\]/g, "")
		.trim()
		.slice(0, 24);
	return cleaned || fallback;
}

export function sanitizeEntry(raw) {
	if (!raw || typeof raw !== "object" || Array.isArray(raw)) return null;
	let clsId = String(raw.cls_id ?? "sorcerer").trim().toLowerCase();
	if (!VALID_CLASSES.has(clsId)) clsId = "sorcerer";
	const fallbackName = clsId.replace(/_/g, " ").replace(/\b\w/g, (c) => c.toUpperCase());
	const heroName = safeName(raw.hero_name, fallbackName);
	const rawId = String(raw.hero_id ?? "").replace(/[^A-Za-z0-9_-]/g, "").slice(0, 32);
	let diff = String(raw.difficulty ?? "normal").trim().toLowerCase();
	if (!VALID_DIFFICULTIES.has(diff)) diff = "normal";
	const dw = clampInt(raw.duel_wins, 0, 99999);
	const dl = clampInt(raw.duel_losses, 0, 99999);
	const ds = clampInt(raw.duel_streak, 0, 999);
	const dbs = Math.max(ds, clampInt(raw.duel_best_streak, 0, 999));
	const realmType = String(raw.realm_type ?? "eternal").trim().toLowerCase() === "seasonal" ? "seasonal" : "eternal";
	const seasonId = realmType === "seasonal" ? String(raw.season_id ?? "").replace(/[^A-Za-z0-9_-]/g, "").slice(0, 24) : "";
	const rawVer = String(raw.verified_status ?? "unverified").trim().toLowerCase();
	const verifiedStatus = rawVer === "offline" ? "offline" : "unverified";
	return {
		hero_id: rawId,
		hero_name: heroName,
		cls_id: clsId,
		realm_type: realmType,
		season_id: seasonId,
		verified_status: verifiedStatus,
		level: clampInt(raw.level, 1, 200),
		highest_floor: clampInt(raw.highest_floor, 1, 999),
		acts_cleared: clampInt(raw.acts_cleared, 0, 50),
		kills: clampInt(raw.kills, 0, 50000),
		world_boss_kills: clampInt(raw.world_boss_kills, 0, 99999),
		difficulty: diff,
		duel_wins: dw,
		duel_losses: dl,
		duel_streak: ds,
		duel_best_streak: dbs,
		elo: clampInt(raw.elo ?? 1000, 100, 4000),
	};
}

export function sanitizePayload(body) {
	if (!body || typeof body !== "object" || Array.isArray(body)) {
		return { ok: false, error: "Request body must be a JSON object." };
	}
	if (body.event_type !== "ashfall-ranking-update") {
		return { ok: false, error: "Unsupported event_type." };
	}
	const cp = body.client_payload;
	if (!cp || typeof cp !== "object" || Array.isArray(cp)) {
		return { ok: false, error: "Missing client_payload object." };
	}
	const outCp = {
		game_version: String(cp.game_version ?? "2.1.0").replace(/[^A-Za-z0-9._-]/g, "").slice(0, 16) || "2.1.0",
	};
	if (cp.entry && typeof cp.entry === "object") {
		const e = sanitizeEntry(cp.entry);
		if (e) outCp.entry = e;
	}
	if (Array.isArray(cp.entries)) {
		const list = [];
		for (const item of cp.entries.slice(0, 10)) {
			const e = sanitizeEntry(item);
			if (e) list.push(e);
		}
		if (list.length > 0) outCp.entries = list;
	}
	if (!outCp.entry && !outCp.entries) {
		return { ok: false, error: "No valid hero ranking entries supplied." };
	}
	return {
		ok: true,
		dispatchBody: {
			event_type: "ashfall-ranking-update",
			client_payload: outCp,
		},
		count: outCp.entries ? outCp.entries.length : 1,
	};
}

export function validateDispatchTarget(env) {
	const repo = String(env?.GITHUB_REPO ?? "dcquijano/ashfall-3d-story").trim();
	if (!REPO_RE.test(repo)) {
		return { ok: false, error: "Invalid server GITHUB_REPO configuration." };
	}
	const allowRaw = String(env?.ALLOWED_REPOS ?? "").trim();
	if (allowRaw) {
		const allowed = new Set(allowRaw.split(",").map((s) => s.trim()).filter(Boolean));
		if (!allowed.has(repo)) {
			return { ok: false, error: "Configured repo is not allowlisted." };
		}
	}
	return { ok: true, repo };
}

async function checkEdgeRateLimit(request) {
	if (typeof caches === "undefined" || !caches.default) return true;
	try {
		const ip = request.headers.get("CF-Connecting-IP") || "unknown";
		const bucket = Math.floor(Date.now() / (RATE_WINDOW_SECONDS * 1000));
		const key = new Request(`https://rate.ashfall.internal/${encodeURIComponent(ip)}/${bucket}`);
		const cached = await caches.default.match(key);
		const used = cached ? Number.parseInt(await cached.text(), 10) || 0 : 0;
		if (used >= RATE_MAX_REQUESTS) return false;
		await caches.default.put(
			key,
			new Response(String(used + 1), {
				headers: { "Cache-Control": `max-age=${RATE_WINDOW_SECONDS}` },
			})
		);
		return true;
	} catch {
		return true;
	}
}

export async function handleRequest(request, env, fetchImpl = fetch) {
	const requestId = crypto.randomUUID();
	const url = new URL(request.url);

	if (request.method === "OPTIONS") {
		return new Response(null, {
			status: 204,
			headers: {
				"Access-Control-Allow-Origin": "*",
				"Access-Control-Allow-Methods": "GET, POST, OPTIONS",
				"Access-Control-Allow-Headers": "Content-Type, User-Agent",
			},
		});
	}

	const target = validateDispatchTarget(env);
	if (request.method === "GET" && (url.pathname === "/" || url.pathname === "/health")) {
		return jsonResponse({
			ok: target.ok,
			service: "ashfall-rankings-relay",
			repo: target.ok ? target.repo : null,
			configured: Boolean(env?.GITHUB_TOKEN && String(env.GITHUB_TOKEN).trim()),
			request_id: requestId,
		});
	}

	if (request.method !== "POST") {
		return jsonResponse({ ok: false, code: "method_not_allowed", message: "Use POST / to push rankings.", request_id: requestId }, 405);
	}

	const ctype = (request.headers.get("Content-Type") || "").toLowerCase();
	if (!ctype.includes("application/json")) {
		return jsonResponse({ ok: false, code: "unsupported_media_type", message: "Content-Type must be application/json.", request_id: requestId }, 415);
	}

	if (!(await checkEdgeRateLimit(request))) {
		logEvent("info", "rate_limited", { request_id: requestId });
		return jsonResponse(
			{ ok: false, code: "rate_limited", message: "Too many sync requests; retry shortly.", request_id: requestId },
			429,
			{ "Retry-After": String(RATE_WINDOW_SECONDS) }
		);
	}

	const token = String(env?.GITHUB_TOKEN ?? "").trim();
	if (!token) {
		logEvent("error", "missing_github_token", { request_id: requestId });
		return jsonResponse({ ok: false, code: "relay_unconfigured", message: "Relay GITHUB_TOKEN secret is not set.", request_id: requestId }, 503);
	}
	if (!target.ok) {
		logEvent("error", "invalid_target", { request_id: requestId });
		return jsonResponse({ ok: false, code: "invalid_target", message: target.error, request_id: requestId }, 500);
	}

	const bodyRead = await readBoundedUtf8(request, MAX_BODY_BYTES);
	if (!bodyRead.ok) {
		logEvent("info", bodyRead.code, { request_id: requestId });
		return jsonResponse({ ok: false, code: bodyRead.code, message: bodyRead.message, request_id: requestId }, bodyRead.status);
	}

	let parsed;
	try {
		parsed = JSON.parse(bodyRead.text);
	} catch {
		return jsonResponse({ ok: false, code: "invalid_json", message: "Malformed JSON body.", request_id: requestId }, 400);
	}

	const check = sanitizePayload(parsed);
	if (!check.ok) {
		logEvent("info", "invalid_payload", { request_id: requestId });
		return jsonResponse({ ok: false, code: "invalid_payload", message: check.error, request_id: requestId }, 422);
	}

	try {
		const ghRes = await fetchImpl(`https://api.github.com/repos/${target.repo}/dispatches`, {
			method: "POST",
			headers: {
				Accept: "application/vnd.github+json",
				Authorization: `Bearer ${token}`,
				"X-GitHub-Api-Version": "2022-11-28",
				"Content-Type": "application/json",
				"User-Agent": "Ashfall3D-Cloudflare-Relay",
			},
			body: JSON.stringify(check.dispatchBody),
			signal: AbortSignal.timeout(UPSTREAM_TIMEOUT_MS),
		});

		if (ghRes.status === 204 || (ghRes.status >= 200 && ghRes.status < 300)) {
			logEvent("info", "dispatch_accepted", { request_id: requestId, repo: target.repo, accepted: check.count });
			return jsonResponse({
				ok: true,
				accepted: check.count,
				repo: target.repo,
				message: "Dispatched to GitHub Actions.",
				request_id: requestId,
			}, 202);
		}

		let ghMsg = "";
		try {
			const errJson = await ghRes.json();
			ghMsg = String(errJson?.message ?? "").slice(0, 80);
		} catch {
			ghMsg = "";
		}
		logEvent("error", "upstream_github_error", { request_id: requestId, status: ghRes.status });
		return jsonResponse({
			ok: false,
			code: "upstream_github_error",
			message: ghMsg ? `GitHub dispatch failed (${ghRes.status}: ${ghMsg}).` : `GitHub dispatch failed (${ghRes.status}).`,
			request_id: requestId,
		}, 502);
	} catch {
		logEvent("error", "upstream_timeout", { request_id: requestId });
		return jsonResponse({ ok: false, code: "upstream_timeout", message: "Timed out reaching GitHub API.", request_id: requestId }, 504);
	}
}

export default {
	async fetch(request, env) {
		return handleRequest(request, env);
	},
};
