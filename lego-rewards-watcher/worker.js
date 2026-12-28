import { DurableObject } from "cloudflare:workers";
var __defProp = Object.defineProperty;
var __name = (target, value) => __defProp(target, "name", { value, configurable: true });

// worker.js
var __defProp2 = Object.defineProperty;
var __name2 = /* @__PURE__ */ __name((target, value) => __defProp2(target, "name", { value, configurable: true }), "__name");
var GRAPHQL_ENDPOINT = "https://www.lego.com/api/graphql/rewardListing";
var QUERY = `fragment Dimensions on Dimensions {
  width
  height
  __typename
}

fragment ListingRewardImageAssetDetails on RewardImageAssetDetails {
  id
  url
  listingDimensions {
    ...Dimensions
    __typename
  }
  __typename
}

query rewardListing($input: RewardListingInputV2) {
  rewardListing: rewardListingV2(input: $input) {
    filterFacets
    paginationDetails {
      page
      size
      lastPage
      firstEntry
      lastEntry
      total
      __typename
    }
    rewards: rewardsV2 {
      id
      title
      pointValue
      startDate
      endDate
      nonLocalisedStartDate
      nonLocalisedEndDate
      rewardId
      urlTitleSlug
      restrictedInCountry
      type
      category
      quantity
      rewardSkus {
        sku
        skuType
        __typename
      }
      new
      images {
        ...ListingRewardImageAssetDetails
        __typename
      }
      __typename
    }
    __typename
  }
}`;
var SNAPSHOT_KEY = "rewards_snapshot";
var SESSION_OVERRIDE_KEY = "session_override";
var AUTH_ALERT_KEY = "auth_alert_sent";
var CHANGES_KEY = "rewards_changes_history";
var MAX_PAGES = 20;
var MAX_STORED_CHANGES = 50;
var worker_default = {
  // The cron fires every minute (2026-11-21). A full check runs every 15 min
  // as before, and every minute from 2 min before to 20 min after a known
  // release time, since drops sell out within minutes. The off-minutes
  // cost one KV read and no LEGO requests.
  async scheduled(event, env, ctx) {
    ctx.waitUntil((async () => {
      const t = new Date(event.scheduledTime ?? Date.now());
      if (t.getUTCMinutes() % 15 === 0 || await nearRelease(env, t.getTime())) await runCheck(env);
    })());
  },
  async fetch(request, env) {
    const url = new URL(request.url);
    if (url.pathname === "/sync" && request.method === "OPTIONS") {
      return new Response(null, { headers: corsHeaders() });
    }
    if (url.pathname === "/sync" && request.method === "POST") {
      return handleSync(request, env, url);
    }
    if (url.pathname === "/status" && request.method === "GET") {
      return handleStatus(env);
    }
    if (url.pathname === "/alerts") {
      return handleAlerts(request, env, url);
    }
    if (url.pathname === "/trigger" && request.method === "POST") {
      return handleTrigger(request, env);
    }
    if (!env.MANUAL_TRIGGER_KEY || url.searchParams.get("key") !== env.MANUAL_TRIGGER_KEY) {
      return new Response("Forbidden", { status: 403 });
    }
    if (url.searchParams.get("testEmail") === "1") {
      const emailResult = await sendEmail(
        env,
        "LEGO Rewards Watcher: test email",
        "If you got this, email alerts are working."
      );
      return new Response(JSON.stringify(emailResult, null, 2), {
        headers: { "content-type": "application/json" }
      });
    }
    if (url.searchParams.get("testBrikStaxPush") === "1") {
      const result2 = await sendBrikStaxPush(
        env,
        "LEGO Rewards Watcher: test push",
        "If you got this, the BrikStax push channel is working."
      );
      return new Response(JSON.stringify(result2, null, 2), {
        headers: { "content-type": "application/json" }
      });
    }
    return new Response(JSON.stringify({ ok: true, note: "worker is alive. POST /trigger to run a check now, GET /status to view recent changes." }, null, 2), {
      headers: { "content-type": "application/json" }
    });
  }
};
function corsHeaders() {
  return {
    "access-control-allow-origin": "https://www.lego.com",
    "access-control-allow-methods": "POST, OPTIONS",
    "access-control-allow-headers": "content-type"
  };
}
__name(corsHeaders, "corsHeaders");
__name2(corsHeaders, "corsHeaders");
async function handleSync(request, env, url) {
  if (!env.SYNC_KEY || url.searchParams.get("key") !== env.SYNC_KEY) {
    return new Response("Forbidden", { status: 403, headers: corsHeaders() });
  }
  let body;
  try {
    body = await request.json();
  } catch {
    return new Response("Bad Request: invalid JSON", { status: 400, headers: corsHeaders() });
  }
  if (!body.authorization) {
    return new Response("Bad Request: missing authorization", { status: 400, headers: corsHeaders() });
  }
  await env.REWARDS_KV.put(
    SESSION_OVERRIDE_KEY,
    JSON.stringify({
      authorization: body.authorization,
      cookie: body.cookie ?? "",
      fffId: body.fffId ?? "",
      sessionCookieId: body.sessionCookieId ?? "",
      visitorGuid: body.visitorGuid ?? "",
      syncedAt: Date.now()
    })
  );
  return new Response(JSON.stringify({ ok: true }), {
    headers: { "content-type": "application/json", ...corsHeaders() }
  });
}
__name(handleSync, "handleSync");
__name2(handleSync, "handleSync");
async function buildHeaders(env) {
  const overrideRaw = await env.REWARDS_KV.get(SESSION_OVERRIDE_KEY);
  const override = overrideRaw ? JSON.parse(overrideRaw) : null;
  return {
    accept: "*/*",
    "content-type": "application/json",
    authorization: override?.authorization || env.LEGO_AUTHORIZATION,
    cookie: override?.cookie || env.LEGO_COOKIE,
    "fff-id": override?.fffId || env.LEGO_FFF_ID,
    "session-cookie-id": override?.sessionCookieId || env.LEGO_SESSION_COOKIE_ID,
    "visitor-guid": override?.visitorGuid || env.LEGO_VISITOR_GUID,
    "x-locale": "en-US",
    origin: "https://www.lego.com",
    referer: "https://www.lego.com/en-us/insiders/rewards",
    "user-agent": "Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/150.0.0.0 Safari/537.36",
    "x-lego-request-id": crypto.randomUUID()
  };
}
__name(buildHeaders, "buildHeaders");
__name2(buildHeaders, "buildHeaders");
function sleep(ms) {
  return new Promise((resolve) => setTimeout(resolve, ms));
}
__name(sleep, "sleep");
__name2(sleep, "sleep");
// Real bug fixed 2026-08-27: every link this Worker ever built used
// `/en-us/insiders/rewards/{slug}` with just the reward's urlTitleSlug --
// wrong path (should be the singular `/en-us/reward/`) and missing a
// required id suffix on the slug itself (confirmed against a real working
// link: ".../reward/stranger-things-sketchbook-na-0fbbc5tk78", not
// ".../insiders/rewards/stranger-things-sketchbook-na"). The GraphQL query
// already fetches `rewardId` for exactly this, it just never got used
// anywhere -- every link sent in an alert or shown on /status has been
// wrong since this Worker existed. Falls back to the bare slug (no
// trailing dash) if rewardId is ever missing, rather than baking a literal
// "undefined" into the URL.
function rewardUrl(slug, rewardId) {
  return `https://www.lego.com/en-us/reward/${slug}${rewardId ? `-${rewardId}` : ""}`;
}
__name(rewardUrl, "rewardUrl");
async function fetchRewardsPage(env, page) {
  const res = await fetch(GRAPHQL_ENDPOINT, {
    method: "POST",
    headers: await buildHeaders(env),
    body: JSON.stringify({
      operationName: "rewardListing",
      variables: {
        input: {
          filters: {},
          pagination: { page },
          sectionId: env.LEGO_SECTION_ID
        }
      },
      query: QUERY
    })
  });
  const rawText = await res.text();
  let payload;
  try {
    payload = JSON.parse(rawText);
  } catch {
    return { error: "non-json-response", status: res.status };
  }
  if (payload.errors && payload.errors.length) {
    return { error: "graphql-error", errors: payload.errors };
  }
  return { listing: payload.data?.rewardListing };
}
__name(fetchRewardsPage, "fetchRewardsPage");
__name2(fetchRewardsPage, "fetchRewardsPage");
async function runCheck(env) {
  const first = await fetchRewardsPage(env, 1);
  if (first.error === "non-json-response") {
    await alertOnce(
      env,
      AUTH_ALERT_KEY,
      `⚠️ LEGO rewards check got a non-JSON response (status ${first.status}). This usually means the session expired and the browser sync hasn't refreshed it recently (visit the rewards page to trigger a re-sync), or LEGO's bot protection blocked the request. If it doesn't recover after a visit, re-capture the cURL and update the Worker secrets as a fallback.`
    );
    return { ok: false, status: first.status, reason: "non-json-response" };
  }
  if (first.error === "graphql-error") {
    await alertOnce(
      env,
      AUTH_ALERT_KEY,
      `⚠️ LEGO rewards GraphQL error: ${first.errors.map((e) => e.message).join("; ")}. Likely an expired session — visit the rewards page to trigger a re-sync, or re-capture the cURL and update the Worker secrets if that doesn't fix it.`
    );
    return { ok: false, reason: "graphql-error", errors: first.errors };
  }
  await env.REWARDS_KV.delete(AUTH_ALERT_KEY);
  let rewards = [...first.listing?.rewards ?? []];
  const pagination = first.listing?.paginationDetails ?? null;
  const lastPage = Math.min(pagination?.lastPage ?? 1, MAX_PAGES);
  let pagesFetched = 1;
  let pageFetchWarning = null;
  for (let page = 2; page <= lastPage; page++) {
    await sleep(300);
    const next = await fetchRewardsPage(env, page);
    if (next.error) {
      pageFetchWarning = `⚠️ Rewards check: failed to fetch page ${page} of ${lastPage} (${next.error}). Only ${rewards.length} of ${pagination?.total ?? "?"} items were checked this run.`;
      break;
    }
    rewards = rewards.concat(next.listing?.rewards ?? []);
    pagesFetched += 1;
  }
  if (pageFetchWarning) {
    await postDiscord(env, pageFetchWarning);
  }
  const current = {};
  for (const r of rewards) {
    current[r.id] = {
      title: r.title,
      pointValue: r.pointValue,
      quantity: r.quantity,
      type: r.type,
      category: r.category,
      restrictedInCountry: r.restrictedInCountry,
      new: r.new,
      slug: r.urlTitleSlug,
      rewardId: r.rewardId,
      endDate: r.endDate,
      startDate: r.startDate
    };
  }
  await backfillHistoryRewardIds(env, current);
  const previousRaw = await env.REWARDS_KV.get(SNAPSHOT_KEY);
  const previous = previousRaw ? JSON.parse(previousRaw) : {};
  const isBaseline = previousRaw === null;
  for (const id in current) {
    if (previous[id]?.wasExpirationAlerted === true) {
      current[id].wasExpirationAlerted = true;
    }
    // Carry the release flags forward unless the release time moved (then
    // the new time gets its own heads-up / live alarm).
    if (previous[id]?.startDate === current[id].startDate) {
      if (previous[id]?.headsUpAlerted) current[id].headsUpAlerted = true;
      if (previous[id]?.liveAlerted) current[id].liveAlerted = true;
    }
  }
  // Items that were already live before this field existed must not fire a
  // "live now" alarm on the first run after the deploy.
  if (!isBaseline && !Object.values(previous).some((p) => "startDate" in p)) {
    for (const id in current) {
      if (!isFuture(current[id].startDate)) current[id].liveAlerted = true;
    }
  }
  const changes = diff(previous, current);
  const notifyWorthy = isBaseline ? [] : changes.filter(isNotifyWorthy);
  if (!isBaseline) {
    await storeChanges(env, changes, rewards);
  }
  if (notifyWorthy.length) {
    const message = formatChanges(notifyWorthy);
    const title = `LEGO Rewards: ${notifyWorthy.length} update${notifyWorthy.length > 1 ? "s" : ""}`;
    // No link for a lone "removed" notification -- that reward's own page
    // will most likely 404 once it's delisted, so there's nothing useful
    // to click through to.
    const clickUrl = notifyWorthy.length === 1 && notifyWorthy[0].kind !== "removed" ? rewardUrl(notifyWorthy[0].after.slug, notifyWorthy[0].after.rewardId) : void 0;
    await postDiscord(env, message);
    const emailResult = await sendEmail(env, title, message);
    if (!emailResult.ok) {
      await postDiscord(env, `⚠️ Email alert failed to send: ${emailResult.reason ?? JSON.stringify(emailResult.body)}`);
    }
    const brikstaxResult = await sendBrikStaxPush(env, title, compactChangesBody(notifyWorthy), clickUrl);
    if (!brikstaxResult.ok) {
      await postDiscord(env, `⚠️ BrikStax push failed to send: ${brikstaxResult.reason ?? JSON.stringify(brikstaxResult.body)}`);
    }
    await queueAlarm(env, title, compactChangesBody(notifyWorthy), clickUrl);
  }
  const expiringItems = isBaseline ? [] : getExpiringItems(current, previous);
  if (expiringItems.length) {
    await storeExpiringHistory(env, expiringItems, rewards);
    const expiringMessage = formatExpiringItems(expiringItems);
    const expiringTitle = `LEGO Rewards: ${expiringItems.length} item${expiringItems.length > 1 ? "s" : ""} expiring soon`;
    const expiringClickUrl = expiringItems.length === 1 ? rewardUrl(expiringItems[0].slug, expiringItems[0].rewardId) : void 0;
    await postDiscord(env, expiringMessage);
    const emailResult = await sendEmail(env, expiringTitle, expiringMessage);
    if (!emailResult.ok) {
      await postDiscord(env, `⚠️ Expiring items email failed: ${emailResult.reason ?? JSON.stringify(emailResult.body)}`);
    }
    const brikstaxResult = await sendBrikStaxPush(env, expiringTitle, compactExpiringBody(expiringItems), expiringClickUrl);
    if (!brikstaxResult.ok) {
      await postDiscord(env, `⚠️ Expiring items BrikStax push failed: ${brikstaxResult.reason ?? JSON.stringify(brikstaxResult.body)}`);
    }
    await queueAlarm(env, expiringTitle, compactExpiringBody(expiringItems), expiringClickUrl);
  }
  for (const item of expiringItems) {
    current[item.id].wasExpirationAlerted = true;
  }
  if (!isBaseline) await releaseAlerts(env, current);
  await env.REWARDS_KV.put(SNAPSHOT_KEY, JSON.stringify(current));
  return {
    ok: true,
    itemCount: rewards.length,
    expectedTotal: pagination?.total ?? null,
    pagesFetched,
    lastPage,
    totalChangeCount: changes.length,
    notifyCount: notifyWorthy.length,
    baseline: isBaseline
  };
}
__name(runCheck, "runCheck");
__name2(runCheck, "runCheck");
// 2026-11-20 (Paul): alert on EVERY status change, including going out of
// stock. Before this only added/removed/restock (0 -> N)/newly-expiring
// changes alerted, so e.g. a reward selling out (N -> 0), a points change or
// an expiry change was stored on /status but never sent anywhere. LEGO's
// quantity field doesn't tick down per redemption (history only ever shows
// 100 / 0 / null), so this doesn't turn into a stream of tiny alerts.
function isNotifyWorthy(change) {
  return true;
}
// One label per change, shared by the email/Discord text, the push body and
// /status. A null/undefined quantity means "unknown", not out of stock.
function changeLabel(c) {
  if (c.kind === "added") return "\u{1F195} New reward listed";
  if (c.kind === "removed") return "\u{1F5D1}️ Removed from rewards";
  const b = c.before?.quantity, a = c.after?.quantity;
  // Before release LEGO lists a reward with quantity 0; that's "coming
  // soon", not sold out (Dragonfly Garden, Grey Castle, Fantasy Adventure
  // Ride: listed 11-17, live 11-20 11 PM, sold out between two checks).
  if (isFuture(c.after?.startDate)) return `\u{1F55A} Coming ${fmtCentral(c.after.startDate)}`;
  if (a === 0 && b !== 0) return "\u{1F6AB} Out of stock";
  if (b === 0 && a !== 0 && a != null) return "\u{1F4E6} Back in stock";
  return "\u{1F504} Changed";
}
__name(changeLabel, "changeLabel");
// Alerts that must ring Paul's phone even on silent (2026-11-20). A Worker
// can't reach Home Assistant on the home LAN, so cliffserver's
// labbrief/lego_alarm.py polls GET /alerts every 15 s and rings the phone.
// Until 2026-12-28 this went through a public ntfy.sh topic; now the alerts
// wait here, readable only with ALERTS_KEY. A Durable Object rather than KV:
// KV reads can lag a write by a minute, too slow for a drop.
var ALERT_KEEP_MS = 7 * 24 * 60 * 60 * 1e3;
export class AlertQueue extends DurableObject {
  constructor(ctx, env) {
    super(ctx, env);
    ctx.storage.sql.exec("CREATE TABLE IF NOT EXISTS alerts (id INTEGER PRIMARY KEY AUTOINCREMENT, at INTEGER NOT NULL, title TEXT NOT NULL, message TEXT NOT NULL, click TEXT, test INTEGER NOT NULL DEFAULT 0)");
  }
  add(title, message, click, test) {
    const now = Date.now();
    this.ctx.storage.sql.exec("DELETE FROM alerts WHERE at < ?", now - ALERT_KEEP_MS);
    return this.ctx.storage.sql.exec("INSERT INTO alerts (at, title, message, click, test) VALUES (?, ?, ?, ?, ?) RETURNING id", now, title, message, click ?? null, test ? 1 : 0).one().id;
  }
  // after === null: only say where the queue is now, so a new reader doesn't replay old alerts.
  after(after) {
    const latest = this.ctx.storage.sql.exec("SELECT COALESCE(MAX(id), 0) AS id FROM alerts").one().id;
    const alerts = after === null ? [] : this.ctx.storage.sql.exec("SELECT * FROM alerts WHERE id > ? ORDER BY id LIMIT 50", after).toArray();
    return { latest, alerts };
  }
}
async function keyMatches(given, expected) {
  if (!expected || !given) return false;
  const enc = new TextEncoder();
  const [a, b] = await Promise.all([given, expected].map((k) => crypto.subtle.digest("SHA-256", enc.encode(k))));
  return crypto.subtle.timingSafeEqual(a, b);
}
async function handleAlerts(request, env, url) {
  const auth = request.headers.get("authorization") || "";
  if (!await keyMatches(auth.replace(/^Bearer /, ""), env.ALERTS_KEY)) return new Response("Forbidden", { status: 403 });
  const queue = env.ALERT_QUEUE.getByName("alerts");
  // POST queues a test alert: the relay logs it and copies it to our ntfy, without ringing.
  if (request.method === "POST") return Response.json({ id: await queue.add("Test", "LEGO alert route test", null, true) });
  if (request.method !== "GET") return new Response("Method not allowed", { status: 405 });
  const after = url.searchParams.get("after");
  if (after !== null && !/^\d{1,15}$/.test(after)) return new Response("Bad after", { status: 400 });
  return Response.json(await queue.after(after === null ? null : Number(after)));
}
async function queueAlarm(env, title, message, clickUrl) {
  try {
    await env.ALERT_QUEUE.getByName("alerts").add(title, message, clickUrl, false);
  } catch (e) {
    await postDiscord(env, `⚠️ Phone alarm queue failed: ${e.message}`);
  }
}
__name(queueAlarm, "queueAlarm");
// Release tracking (2026-11-21, after Dragonfly Garden / Grey Castle /
// Fantasy Adventure Ride went live at 11 PM and sold out between two
// 15-minute checks with no alert at all).
function isFuture(iso) {
  return !!iso && new Date(iso).getTime() > Date.now();
}
function fmtCentral(iso) {
  if (!iso) return "—";
  return new Date(iso).toLocaleString("en-US", { timeZone: "America/Chicago", weekday: "short", month: "short", day: "numeric", hour: "numeric", minute: "2-digit" });
}
var HEADS_UP_MS = 60 * 60 * 1e3;
var LIVE_WINDOW_MS = 30 * 60 * 1e3;
async function nearRelease(env, now) {
  const raw = await env.REWARDS_KV.get(SNAPSHOT_KEY);
  if (!raw) return false;
  for (const item of Object.values(JSON.parse(raw))) {
    if (!item.startDate) continue;
    const d = new Date(item.startDate).getTime() - now;
    if (d <= 2 * 60 * 1e3 && d >= -20 * 60 * 1e3) return true;
    // Also catch the heads-up minute if it falls between 15-min checks.
    if (!item.headsUpAlerted && d > 0 && d <= HEADS_UP_MS) return true;
  }
  return false;
}
async function sendAllChannels(env, title, longText, shortText, clickUrl) {
  await postDiscord(env, longText);
  const emailResult = await sendEmail(env, title, longText);
  if (!emailResult.ok) await postDiscord(env, `⚠️ Email alert failed to send: ${emailResult.reason ?? JSON.stringify(emailResult.body)}`);
  const pushResult = await sendBrikStaxPush(env, title, shortText, clickUrl);
  if (!pushResult.ok) await postDiscord(env, `⚠️ BrikStax push failed to send: ${pushResult.reason ?? JSON.stringify(pushResult.body)}`);
  await queueAlarm(env, title, shortText, clickUrl);
}
async function releaseAlerts(env, current) {
  const now = Date.now();
  const soon = [], live = [];
  for (const [id, item] of Object.entries(current)) {
    if (!item.startDate) continue;
    const d = new Date(item.startDate).getTime() - now;
    if (d > 0 && d <= HEADS_UP_MS && !item.headsUpAlerted) {
      soon.push({ id, ...item });
      item.headsUpAlerted = true;
    }
    if (d <= 0 && !item.liveAlerted) {
      if (-d < LIVE_WINDOW_MS) live.push({ id, ...item });
      item.liveAlerted = true;
    }
  }
  const one = (list) => list.length === 1 ? rewardUrl(list[0].slug, list[0].rewardId) : void 0;
  if (soon.length) {
    const title = `LEGO drop at ${fmtCentral(soon[0].startDate)}`;
    const lines = soon.map((i) => `\u{23F0} **${i.title}** — ${i.pointValue} pts, live ${fmtCentral(i.startDate)}\n${rewardUrl(i.slug, i.rewardId)}`);
    await sendAllChannels(env, title, `LEGO Insiders Rewards: going live within the hour\n${lines.join("\n")}`,
      soon.map((i) => `${i.title} (${i.pointValue} pts)`).join(", ") + " — get ready", one(soon));
  }
  if (live.length) {
    const title = `LEGO drop LIVE NOW: ${live.length} reward${live.length > 1 ? "s" : ""}`;
    const lines = live.map((i) => `\u{1F7E2} **${i.title}** — ${i.pointValue} pts, qty ${i.quantity ?? "—"}\n${rewardUrl(i.slug, i.rewardId)}`);
    await sendAllChannels(env, title, `LEGO Insiders Rewards: live now\n${lines.join("\n")}`,
      live.map((i) => `${i.title} (${i.pointValue} pts)`).join(", "), one(live));
  }
}
__name(isNotifyWorthy, "isNotifyWorthy");
__name2(isNotifyWorthy, "isNotifyWorthy");
function getExpiringItems(current, previous) {
  const expiring = [];
  const sevenDaysMs = 7 * 24 * 60 * 60 * 1e3;
  const now = Date.now();
  for (const id in current) {
    const item = current[id];
    const wasAlerted = previous[id]?.wasExpirationAlerted === true;
    if (item.endDate && !wasAlerted && item.quantity > 0) {
      const expiresIn = new Date(item.endDate) - now;
      if (expiresIn > 0 && expiresIn < sevenDaysMs) {
        expiring.push({ id, ...item });
      }
    }
  }
  return expiring;
}
__name(getExpiringItems, "getExpiringItems");
__name2(getExpiringItems, "getExpiringItems");
function diff(previous, current) {
  const changes = [];
  const allIds = /* @__PURE__ */ new Set([...Object.keys(previous), ...Object.keys(current)]);
  for (const id of allIds) {
    const before = previous[id];
    const after = current[id];
    if (!before && after) {
      changes.push({ kind: "added", id, after });
      continue;
    }
    if (before && !after) {
      changes.push({ kind: "removed", id, before });
      continue;
    }
    if (!before || !after) continue;
    const fields = [];
    if (before.quantity !== after.quantity) {
      fields.push(`quantity ${before.quantity ?? "—"} → ${after.quantity ?? "—"}`);
    }
    if (before.pointValue !== after.pointValue) {
      fields.push(`points ${before.pointValue ?? "—"} → ${after.pointValue ?? "—"}`);
    }
    if (before.restrictedInCountry !== after.restrictedInCountry) {
      fields.push(`restricted ${before.restrictedInCountry} → ${after.restrictedInCountry}`);
    }
    if (before.type !== after.type) {
      fields.push(`type ${before.type} → ${after.type}`);
    }
    if (before.endDate !== after.endDate) {
      fields.push(`expiration ${before.endDate ?? "—"} → ${after.endDate ?? "—"}`);
    }
    // Snapshots from before 2026-11-21 have no startDate key; don't report
    // every item as "changed" on the first run.
    if ("startDate" in before && before.startDate !== after.startDate) {
      fields.push(`release ${fmtCentral(before.startDate)} → ${fmtCentral(after.startDate)}`);
    }
    if (fields.length) {
      changes.push({ kind: "changed", id, before, after, fields });
    }
  }
  return changes;
}
__name(diff, "diff");
__name2(diff, "diff");
function formatChanges(changes) {
  const lines = changes.map((c) => {
    // "removed" only ever has `before` (the item is gone from the current
    // fetch by definition -- that's what makes it "removed") -- handled
    // first and separately since every other branch here assumes `c.after`
    // exists, which would throw for this kind. No link included since the
    // reward's own page will most likely 404 once it's delisted.
    if (c.kind === "removed") {
      return `\u{1F5D1}️ Removed from rewards: **${c.before.title}** — was ${c.before.pointValue} pts`;
    }
    const url = rewardUrl(c.after.slug, c.after.rewardId);
    const expiration = c.after.endDate ? ` — expires ${new Date(c.after.endDate).toLocaleDateString()}` : "";
    if (c.kind === "added") {
      const avail = isFuture(c.after.startDate) ? `goes live ${fmtCentral(c.after.startDate)}` : `qty ${c.after.quantity ?? "—"}`;
      return `\u{1F195} New reward listed: **${c.after.title}** — ${c.after.pointValue} pts, ${avail}${expiration}
${url}`;
    }
    return `${changeLabel(c)}: **${c.after.title}** — ${c.fields.join(", ")} (${c.after.pointValue} pts)${expiration}
${url}`;
  });
  return `LEGO Insiders Rewards alert:
${lines.join("\n")}`;
}
__name(formatChanges, "formatChanges");
__name2(formatChanges, "formatChanges");
function formatExpiringItems(items) {
  const lines = items.map((item) => {
    const url = rewardUrl(item.slug, item.rewardId);
    const expiresDate = new Date(item.endDate);
    const daysLeft = Math.ceil((expiresDate - Date.now()) / (24 * 60 * 60 * 1e3));
    return `⏰ **${item.title}** — ${item.pointValue} pts, expires in ${daysLeft} day${daysLeft !== 1 ? "s" : ""} (${expiresDate.toLocaleDateString()})
${url}`;
  });
  return `LEGO Insiders Rewards expiring soon:
${lines.join("\n")}`;
}
__name(formatExpiringItems, "formatExpiringItems");
__name2(formatExpiringItems, "formatExpiringItems");
async function postDiscord(env, content) {
  if (!env.DISCORD_WEBHOOK_URL) return;
  const chunks = content.match(/[\s\S]{1,1900}/g) ?? [content];
  for (const chunk of chunks) {
    await fetch(env.DISCORD_WEBHOOK_URL, {
      method: "POST",
      headers: { "content-type": "application/json" },
      body: JSON.stringify({ content: chunk })
    });
  }
}
__name(postDiscord, "postDiscord");
__name2(postDiscord, "postDiscord");
async function sendBrikStaxPush(env, title, body, clickUrl) {
  if (!env.BRIKSTAX_PUSH_SECRET) {
    return { ok: false, reason: "missing BRIKSTAX_PUSH_SECRET secret" };
  }
  try {
    const res = await env.BRIKSTAX_WORKER.fetch("https://brikstax-worker.paul-olsen1684.workers.dev/push/send", {
      method: "POST",
      headers: {
        "content-type": "application/json",
        "x-brikstax-push-secret": env.BRIKSTAX_PUSH_SECRET
      },
      body: JSON.stringify({
        title,
        body,
        topic: "dev_alerts",
        ...clickUrl ? { url: clickUrl } : {}
      })
    });
    const rawText = await res.text();
    let data;
    try {
      data = JSON.parse(rawText);
    } catch {
      data = { raw: rawText.slice(0, 300) };
    }
    if (!res.ok) return { ok: false, status: res.status, body: data };
    return { ok: true };
  } catch (e) {
    return { ok: false, reason: e.message };
  }
}
__name(sendBrikStaxPush, "sendBrikStaxPush");
__name2(sendBrikStaxPush, "sendBrikStaxPush");
function compactChangesBody(notifyWorthy) {
  if (notifyWorthy.length === 1) {
    const c = notifyWorthy[0];
    if (c.kind === "removed") return `${c.before.title} — removed from rewards`;
    return c.kind === "added" ? `${c.after.title} — ${c.after.pointValue} pts, ${isFuture(c.after.startDate) ? `goes live ${fmtCentral(c.after.startDate)}` : `qty ${c.after.quantity ?? "—"}`}` : `${c.after.title} — ${changeLabel(c).replace(/^\S+\s/, "").toLowerCase()} (${c.fields.join(", ")})`;
  }
  // .before covers "removed" (no .after exists); every other kind has .after.
  return notifyWorthy.map((c) => (c.after ?? c.before).title).join(", ");
}
__name(compactChangesBody, "compactChangesBody");
__name2(compactChangesBody, "compactChangesBody");
function compactExpiringBody(items) {
  if (items.length === 1) {
    const daysLeft = Math.ceil((new Date(items[0].endDate) - Date.now()) / (24 * 60 * 60 * 1e3));
    return `${items[0].title} — expires in ${daysLeft} day${daysLeft !== 1 ? "s" : ""}`;
  }
  return items.map((i) => i.title).join(", ");
}
__name(compactExpiringBody, "compactExpiringBody");
__name2(compactExpiringBody, "compactExpiringBody");
async function sendEmail(env, subject, textBody) {
  if (!env.RESEND_API_KEY || !env.ALERT_EMAIL) {
    return { ok: false, reason: "missing RESEND_API_KEY or ALERT_EMAIL secret/var" };
  }
  const res = await fetch("https://api.resend.com/emails", {
    method: "POST",
    headers: {
      authorization: `Bearer ${env.RESEND_API_KEY}`,
      "content-type": "application/json"
    },
    body: JSON.stringify({
      from: "LEGO Rewards Watcher <onboarding@resend.dev>",
      to: [env.ALERT_EMAIL],
      subject,
      text: textBody
    })
  });
  const bodyText = await res.text();
  let body;
  try {
    body = JSON.parse(bodyText);
  } catch {
    body = bodyText;
  }
  if (!res.ok) {
    return { ok: false, status: res.status, body };
  }
  return { ok: true, status: res.status, body };
}
__name(sendEmail, "sendEmail");
__name2(sendEmail, "sendEmail");
async function alertOnce(env, key, message) {
  const alreadySent = await env.REWARDS_KV.get(key);
  if (alreadySent) return;
  await postDiscord(env, message);
  await env.REWARDS_KV.put(key, "1", { expirationTtl: 60 * 60 * 24 });
}
__name(alertOnce, "alertOnce");
__name2(alertOnce, "alertOnce");
async function storeChanges(env, changes, rewards) {
  if (!changes.length) return;
  const historyRaw = await env.REWARDS_KV.get(CHANGES_KEY);
  let history = historyRaw ? JSON.parse(historyRaw) : [];
  for (const change of changes) {
    // Real bug fixed 2026-08-27: a "removed" change's item is, by
    // definition, no longer in the current `rewards` fetch -- that's what
    // makes it "removed". The old `if (!reward) continue` here silently
    // dropped every single removal before it was ever stored, so it never
    // showed on /status and there was never any record of when an item
    // disappeared, even though diff() correctly detected it. Only look the
    // reward up in the current fetch for kinds that should actually be in
    // it; a removal has no current fetch data to look up at all, and no
    // stored imageUrl either (the snapshot never captured one), so it
    // falls back to no image -- handleStatus already renders that
    // gracefully ("No image").
    const reward = change.kind === "removed" ? null : rewards.find((r) => r.id === change.id);
    if (!reward && change.kind !== "removed") continue;
    const imageUrl = reward?.images?.[0]?.url || null;
    history.unshift({
      id: change.id,
      title: change.after?.title || change.before?.title,
      slug: change.after?.slug || change.before?.slug,
      rewardId: change.after?.rewardId || change.before?.rewardId,
      imageUrl,
      kind: change.kind,
      timestamp: Date.now(),
      quantity: change.after?.quantity ?? change.before?.quantity,
      pointValue: change.after?.pointValue ?? change.before?.pointValue,
      beforeQty: change.before?.quantity,
      afterQty: change.after?.quantity,
      label: changeLabel(change),
      fields: change.fields
    });
  }
  history = history.slice(0, MAX_STORED_CHANGES);
  await env.REWARDS_KV.put(CHANGES_KEY, JSON.stringify(history));
}
__name(storeChanges, "storeChanges");
// One-time-per-entry backfill, added 2026-08-27 alongside the rewardId
// link fix: every history entry stored before that fix has no rewardId at
// all (it didn't exist as a tracked field yet), and storeChanges/
// storeExpiringHistory only ever touch an entry again if that specific
// reward has a NEW change -- for anything that doesn't restock/expire
// again, its /status link would stay broken indefinitely otherwise. Runs
// every check, but each entry only gets rewritten once (skips anything
// that already has rewardId), so this is cheap after the first pass.
async function backfillHistoryRewardIds(env, current) {
  const historyRaw = await env.REWARDS_KV.get(CHANGES_KEY);
  if (!historyRaw) return;
  const history = JSON.parse(historyRaw);
  let changed = false;
  for (const entry of history) {
    if (entry.rewardId) continue;
    const live = current[entry.id];
    if (live?.rewardId) {
      entry.rewardId = live.rewardId;
      changed = true;
    }
  }
  if (changed) {
    await env.REWARDS_KV.put(CHANGES_KEY, JSON.stringify(history));
  }
}
__name(backfillHistoryRewardIds, "backfillHistoryRewardIds");
__name2(storeChanges, "storeChanges");
// "Expiring soon" alerts (getExpiringItems) were always a completely
// separate path from diff()/storeChanges -- never written into
// CHANGES_KEY, so they never showed up on /status at all, matching the
// .badge-expire CSS rule that's existed but had nothing that ever set it.
// Added 2026-08-27 alongside the "removed" fix above, same shared history
// list so /status can show every kind of thing this Worker actually
// tracks, not just two of the four.
async function storeExpiringHistory(env, expiringItems, rewards) {
  if (!expiringItems.length) return;
  const historyRaw = await env.REWARDS_KV.get(CHANGES_KEY);
  let history = historyRaw ? JSON.parse(historyRaw) : [];
  for (const item of expiringItems) {
    const reward = rewards.find((r) => r.id === item.id);
    const imageUrl = reward?.images?.[0]?.url || null;
    history.unshift({
      id: item.id,
      title: item.title,
      slug: item.slug,
      rewardId: item.rewardId,
      imageUrl,
      kind: "expiring",
      timestamp: Date.now(),
      quantity: item.quantity,
      pointValue: item.pointValue,
      endDate: item.endDate
    });
  }
  history = history.slice(0, MAX_STORED_CHANGES);
  await env.REWARDS_KV.put(CHANGES_KEY, JSON.stringify(history));
}
__name(storeExpiringHistory, "storeExpiringHistory");
async function handleTrigger(request, env) {
  let body;
  try {
    body = await request.json();
  } catch {
    return new Response(JSON.stringify({ error: "Invalid JSON" }), { status: 400, headers: { "content-type": "application/json" } });
  }
  if (!env.MANUAL_TRIGGER_KEY || body.key !== env.MANUAL_TRIGGER_KEY) {
    return new Response(JSON.stringify({ error: "Unauthorized" }), { status: 401, headers: { "content-type": "application/json" } });
  }
  const result = await runCheck(env);
  return new Response(JSON.stringify({ ok: true, result }), { status: 200, headers: { "content-type": "application/json" } });
}
__name(handleTrigger, "handleTrigger");
__name2(handleTrigger, "handleTrigger");
async function handleStatus(env) {
  const historyRaw = await env.REWARDS_KV.get(CHANGES_KEY);
  const history = historyRaw ? JSON.parse(historyRaw) : [];
  // Was slice(0, 3) -- showed only the 3 most recent changes even though
  // up to MAX_STORED_CHANGES (50) are actually kept in KV. Now shows
  // everything that's stored, so removals (and everything else) are
  // actually visible here instead of scrolling off after the next couple
  // of changes.
  const recent = history;
  const triggerKey = env.MANUAL_TRIGGER_KEY || "";
  const html = `<!DOCTYPE html>
<html>
<head>
  <meta charset="utf-8">
  <meta name="viewport" content="width=device-width, initial-scale=1">
  <title>LEGO Insiders Rewards — Latest Changes</title>
  <style>
    * { margin: 0; padding: 0; box-sizing: border-box; }
    body {
      font-family: -apple-system, BlinkMacSystemFont, "Segoe UI", Roboto, sans-serif;
      background: #f5f5f5;
      padding: 20px;
    }
    .container { max-width: 1200px; margin: 0 auto; }
    h1 {
      color: #333;
      margin-bottom: 30px;
      text-align: center;
      font-size: 28px;
    }
    .changes {
      display: grid;
      grid-template-columns: repeat(auto-fit, minmax(300px, 1fr));
      gap: 20px;
    }
    .card {
      background: white;
      border-radius: 8px;
      overflow: hidden;
      box-shadow: 0 2px 8px rgba(0,0,0,0.1);
      transition: transform 0.2s;
    }
    .card:hover { transform: translateY(-4px); box-shadow: 0 4px 16px rgba(0,0,0,0.15); }
    .card-image {
      width: 100%;
      height: 200px;
      background: #f0f0f0;
      display: flex;
      align-items: center;
      justify-content: center;
      overflow: hidden;
    }
    .card-image img {
      width: 100%;
      height: 100%;
      object-fit: contain;
      padding: 10px;
    }
    .card-body {
      padding: 16px;
    }
    .card-badge {
      display: inline-block;
      font-size: 12px;
      font-weight: 600;
      padding: 4px 8px;
      border-radius: 4px;
      margin-bottom: 8px;
      text-transform: uppercase;
    }
    .badge-new { background: #d4edda; color: #155724; }
    .badge-restock { background: #cfe2ff; color: #084298; }
    .badge-expire { background: #fff3cd; color: #664d03; }
    .badge-removed { background: #f8d7da; color: #721c24; }
    .card.is-removed .card-image { opacity: .5; }
    .card-title {
      font-size: 16px;
      font-weight: 600;
      color: #333;
      margin-bottom: 8px;
      line-height: 1.3;
    }
    .card-meta {
      font-size: 13px;
      color: #666;
      margin-bottom: 12px;
    }
    .card-meta span { display: block; margin-bottom: 4px; }
    .card-link {
      display: inline-block;
      background: #0066cc;
      color: white;
      text-decoration: none;
      padding: 8px 12px;
      border-radius: 4px;
      font-size: 13px;
      transition: background 0.2s;
    }
    .card-link:hover { background: #0052a3; }
    .empty {
      text-align: center;
      padding: 40px 20px;
      color: #999;
      font-size: 16px;
    }
    .header-bar {
      display: flex;
      justify-content: space-between;
      align-items: center;
      margin-bottom: 30px;
    }
    .refresh-btn {
      background: #28a745;
      color: white;
      border: none;
      padding: 10px 16px;
      border-radius: 4px;
      font-size: 14px;
      font-weight: 600;
      cursor: pointer;
      transition: background 0.2s;
    }
    .refresh-btn:hover { background: #218838; }
    .refresh-btn:disabled { background: #ccc; cursor: not-allowed; }
    .status-message {
      font-size: 13px;
      padding: 8px 12px;
      border-radius: 4px;
      margin-top: 8px;
    }
    .status-message.success { background: #d4edda; color: #155724; }
    .status-message.error { background: #f8d7da; color: #721c24; }
  </style>
</head>
<body>
  <div class="container">
    <div class="header-bar">
      <h1 style="margin-bottom: 0;">\u{1F3C6} LEGO Insiders Rewards — Latest Changes (${recent.length})</h1>
      <div>
        <button class="refresh-btn" id="refreshBtn" onclick="triggerRefresh()">\u{1F504} Refresh</button>
        <div class="status-message" id="statusMsg" style="display: none;"></div>
      </div>
    </div>
    <div class="changes">
      ${recent.length ? recent.map((item) => {
    const date = new Date(item.timestamp).toLocaleString();
    // Four real kinds now, not two -- "removed"/"expiring" used to either
    // get silently dropped before ever reaching this page (removed) or
    // never stored here at all (expiring, a fully separate alert path).
    // badge-expire's CSS rule existed before this and had nothing that
    // ever set it -- this was clearly meant to happen and never got wired
    // up the rest of the way.
    let badgeClass = "badge-new";
    let badgeText = "\u{1F195} New";
    if (item.kind === "changed") {
      // Older entries have no label; they were all restocks (the only
      // "changed" kind that used to alert).
      badgeText = item.label || "\u{1F4E6} Back in stock";
      badgeClass = badgeText.includes("Out of stock") ? "badge-removed" : badgeText.includes("Changed") ? "badge-expire" : "badge-restock";
    } else if (item.kind === "removed") {
      badgeClass = "badge-removed";
      badgeText = "\u{1F5D1}️ Removed";
    } else if (item.kind === "expiring") {
      badgeClass = "badge-expire";
      badgeText = "⏳ Expiring Soon";
    }
    const isRemoved = item.kind === "removed";
    const url = rewardUrl(item.slug, item.rewardId);
    let metaLine;
    if (item.kind === "changed") {
      metaLine = item.fields?.length ? `<span>${item.fields.join("<br>")}</span>` : `<span>qty: ${item.beforeQty} → <strong>${item.afterQty}</strong></span>`;
    } else if (item.kind === "expiring") {
      const daysLeft = Math.ceil((new Date(item.endDate).getTime() - Date.now()) / (24 * 60 * 60 * 1e3));
      metaLine = `<span>expires in <strong>${daysLeft}</strong> day${daysLeft !== 1 ? "s" : ""}</span>`;
    } else {
      metaLine = `<span>qty: <strong>${item.quantity}</strong></span>`;
    }
    return `
      <div class="card${isRemoved ? " is-removed" : ""}">
        <div class="card-image">
          ${item.imageUrl ? `<img src="${item.imageUrl}" alt="${item.title}">` : '<span style="color:#ccc;">No image</span>'}
        </div>
        <div class="card-body">
          <span class="card-badge ${badgeClass}">${badgeText}</span>
          <div class="card-title">${item.title}</div>
          <div class="card-meta">
            <span><strong>${item.pointValue}</strong> points</span>
            ${metaLine}
            <span style="font-size: 12px; color: #999; margin-top: 8px;">${date}</span>
          </div>
          ${isRemoved ? '<span style="font-size: 12px; color: #999;">No longer listed — link likely 404s</span>' : `<a href="${url}" target="_blank" class="card-link">View on LEGO.com →</a>`}
        </div>
      </div>
        `;
  }).join("") : '<div class="empty">No recent changes yet</div>'}
    </div>
  </div>
  <script>
    const TRIGGER_KEY = '${triggerKey}';
    const statusMsg = document.getElementById('statusMsg');
    const refreshBtn = document.getElementById('refreshBtn');

    async function triggerRefresh() {
      if (!TRIGGER_KEY) {
        showStatus('Error: Trigger key not configured', 'error');
        return;
      }

      refreshBtn.disabled = true;
      refreshBtn.textContent = '⏳ Running...';

      try {
        const response = await fetch('/trigger', {
          method: 'POST',
          headers: { 'content-type': 'application/json' },
          body: JSON.stringify({ key: TRIGGER_KEY }),
        });

        if (!response.ok) {
          showStatus('Failed to trigger check', 'error');
          return;
        }

        showStatus('✅ Check running — page will refresh in 5 seconds', 'success');
        setTimeout(() => window.location.reload(), 5000);
      } catch (e) {
        showStatus('Error: ' + e.message, 'error');
      } finally {
        refreshBtn.disabled = false;
        refreshBtn.textContent = '\u{1F504} Refresh';
      }
    }

    function showStatus(message, type) {
      statusMsg.textContent = message;
      statusMsg.className = 'status-message ' + type;
      statusMsg.style.display = 'block';
    }
  <\/script>
</body>
</html>`;
  return new Response(html, {
    headers: { "content-type": "text/html; charset=utf-8" }
  });
}
__name(handleStatus, "handleStatus");
__name2(handleStatus, "handleStatus");
export {
  worker_default as default
};
//# sourceMappingURL=worker.js.map
