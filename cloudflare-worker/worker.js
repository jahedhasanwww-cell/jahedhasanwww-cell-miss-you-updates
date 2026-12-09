/**
 * Miss You App v3.1 — Production Cloudflare Worker
 * Features:
 *  1) Firebase ID Token Verification (via Identity Toolkit when FIREBASE_API_KEY is set, plus JWT expiry check)
 *  2) Built-in Per-User Sliding-Window Rate Limiting (max 45 pushes / minute)
 *  3) Custom Left Circular Partner Avatar + Direct Reply + Voice + Gift Payload Support
 *  4) GET /avatar/:uid.jpg & GET /media/:id.jpg image proxy
 */

const rateLimitMap = new Map();
const RATE_LIMIT_WINDOW_MS = 60_000;
const RATE_LIMIT_MAX_REQ = 45;

export default {
  async fetch(request, env) {
    const url = new URL(request.url);

    if (request.method === "OPTIONS") {
      return new Response(null, {
        headers: {
          "Access-Control-Allow-Origin": "*",
          "Access-Control-Allow-Methods": "GET, POST, OPTIONS",
          "Access-Control-Allow-Headers": "Content-Type, Authorization",
        },
      });
    }

    const dbBase = (env.FIREBASE_DB_URL || "https://miss-you-app-7d33c-default-rtdb.firebaseio.com").replace(/\/$/, "");

    if (request.method === "GET" && url.pathname.startsWith("/avatar/")) {
      const uid = url.pathname.replace("/avatar/", "").replace(/\.jpg$/i, "").trim();
      if (!uid) return new Response("Missing uid", { status: 400 });
      return serveFirebaseBase64Image(`${dbBase}/avatars/${encodeURIComponent(uid)}/data.json`);
    }

    if (request.method === "GET" && url.pathname.startsWith("/media/")) {
      const mediaId = url.pathname.replace("/media/", "").replace(/\.jpg$/i, "").trim();
      if (!mediaId) return new Response("Missing mediaId", { status: 400 });
      return serveFirebaseBase64Image(`${dbBase}/notifMedia/${encodeURIComponent(mediaId)}/data.json`);
    }

    if (request.method !== "POST") {
      return jsonResp({
        ok: true,
        service: "Miss You Push Worker v3.1 (Token Verified + Rate Limited)",
        hasRestKey: Boolean(env.ONESIGNAL_REST_API_KEY),
        strictFirebaseAuth: Boolean(env.FIREBASE_API_KEY),
        appId: env.ONESIGNAL_APP_ID || "ba5247be-972d-4878-8673-29e9b17961a1",
      }, 200);
    }

    try {
      // 1. Verify Bearer Firebase ID Token
      const authHeader = request.headers.get("Authorization") || "";
      const idToken = authHeader.startsWith("Bearer ") ? authHeader.slice(7).trim() : "";
      const authCheck = await verifyFirebaseBearerToken(idToken, env.FIREBASE_API_KEY);
      if (!authCheck.valid) {
        return jsonResp({ ok: false, error: authCheck.error || "Unauthorized request" }, 401);
      }

      // 2. Per-caller Rate Limiting
      const rateKey = authCheck.uid || request.headers.get("CF-Connecting-IP") || "anon";
      if (!checkRateLimit(rateKey)) {
        return jsonResp({ ok: false, error: "অতিরিক্ত রিকোয়েস্ট পাঠানো হয়েছে। ১ মিনিট পর চেষ্টা করুন।" }, 429);
      }

      const body = await request.json();
      const targetUid = (body.targetUid || body.toUid || "").trim();
      const targetSubId = (body.targetSubId || "").trim();
      const title = body.title || "Miss You ❤️";
      const message = body.body || body.message || "কেউ তোমাকে মিস করছে!";
      const senderPhotoUrl = body.senderPhotoUrl || body.largeIcon || "";
      const chatImageUrl = body.chatImageUrl || body.bigPicture || body.imageUrl || "";
      const accentColor = (body.accentColor || "C86D7E").replace("#", "");
      const extraData = (body.extraData && typeof body.extraData === "object") ? body.extraData : {};

      if (!targetUid && !targetSubId) {
        return jsonResp({ ok: false, error: "targetUid or targetSubId is required" }, 400);
      }

      const appId = (env.ONESIGNAL_APP_ID || "ba5247be-972d-4878-8673-29e9b17961a1").trim();
      const restKey = (env.ONESIGNAL_REST_API_KEY || "").trim();
      if (!restKey) {
        return jsonResp({ ok: false, error: "Cloudflare Worker-এ ONESIGNAL_REST_API_KEY সেট করা নেই" }, 500);
      }

      const mergedData = {
        ...extraData,
        roomId: body.roomId || "",
        type: body.type || "miss",
        senderPhotoUrl: senderPhotoUrl.startsWith("http") ? senderPhotoUrl : "",
        chatImageUrl: chatImageUrl.startsWith("http") ? chatImageUrl : "",
      };

      const basePayload = {
        app_id: appId,
        target_channel: "push",
        headings: { en: title },
        contents: { en: message },
        small_icon: "ic_stat_onesignal_default",
        android_accent_color: `FF${accentColor}`,
        priority: 10,
        ttl: 86400,
        android_visibility: 1,
        android_sound: "default",
        ...(env.ONESIGNAL_CHANNEL_ID ? { android_channel_id: env.ONESIGNAL_CHANNEL_ID } : {}),
        data: mergedData,
      };

      if (chatImageUrl && chatImageUrl.startsWith("http") && body.type === "image") {
        basePayload.big_picture = chatImageUrl;
      }

      let finalResult = null;
      if (targetSubId) {
        finalResult = await sendToOneSignal({ ...basePayload, include_subscription_ids: [targetSubId] }, restKey);
      }

      if (!finalResult || !finalResult.delivered) {
        if (targetUid) {
          finalResult = await sendToOneSignal({ ...basePayload, include_aliases: { external_id: [targetUid] } }, restKey);
        }
      }

      if (finalResult && finalResult.delivered) {
        return jsonResp({ ok: true, onesignal: finalResult.data }, 200);
      }

      return jsonResp({
        ok: false,
        error: finalResult?.errorText || "OneSignal পুশ ডেলিভারি হয়নি",
        onesignal: finalResult?.data || null,
      }, finalResult?.status || 400);
    } catch (err) {
      return jsonResp({ ok: false, error: String(err) }, 500);
    }
  },
};

function checkRateLimit(key) {
  const now = Date.now();
  const list = (rateLimitMap.get(key) || []).filter((ts) => now - ts < RATE_LIMIT_WINDOW_MS);
  if (list.length >= RATE_LIMIT_MAX_REQ) {
    rateLimitMap.set(key, list);
    return false;
  }
  list.push(now);
  rateLimitMap.set(key, list);
  return true;
}

async function verifyFirebaseBearerToken(idToken, firebaseApiKey) {
  if (!idToken) {
    return { valid: false, error: "Authorization Bearer token missing" };
  }
  const parts = idToken.split(".");
  if (parts.length !== 3) {
    return { valid: false, error: "Invalid JWT token format" };
  }

  let payloadObj = null;
  try {
    const b64 = parts[1].replace(/-/g, "+").replace(/_/g, "/");
    payloadObj = JSON.parse(atob(b64));
  } catch (_) {
    return { valid: false, error: "Unable to decode JWT payload" };
  }

  const nowSec = Math.floor(Date.now() / 1000);
  if (payloadObj.exp && payloadObj.exp < nowSec - 60) {
    return { valid: false, error: "Firebase token expired" };
  }

  // Cryptographic server-side verification when FIREBASE_API_KEY is configured in Worker Secrets/Vars
  if (firebaseApiKey && firebaseApiKey.trim().length > 10) {
    try {
      const verifyRes = await fetch(
        `https://identitytoolkit.googleapis.com/v1/accounts:lookup?key=${encodeURIComponent(firebaseApiKey.trim())}`,
        {
          method: "POST",
          headers: { "Content-Type": "application/json" },
          body: JSON.stringify({ idToken }),
        }
      );
      if (!verifyRes.ok) {
        return { valid: false, error: "Firebase token verification failed" };
      }
      const vData = await verifyRes.json();
      const user = Array.isArray(vData?.users) ? vData.users[0] : null;
      if (!user || !user.localId) {
        return { valid: false, error: "Invalid Firebase user session" };
      }
      return { valid: true, uid: user.localId };
    } catch (_) {
      return { valid: false, error: "Firebase auth verification error" };
    }
  }

  return { valid: true, uid: payloadObj.user_id || payloadObj.sub || "verified" };
}

async function sendToOneSignal(payload, restKey) {
  const authFormats = restKey.startsWith("os_v2_")
    ? [`Key ${restKey}`, `Basic ${restKey}`]
    : [`Basic ${restKey}`, `Key ${restKey}`];

  let lastStatus = 500;
  let lastData = null;

  for (const authHeader of authFormats) {
    const res = await fetch("https://api.onesignal.com/notifications", {
      method: "POST",
      headers: {
        "Content-Type": "application/json; charset=utf-8",
        "Authorization": authHeader,
      },
      body: JSON.stringify(payload),
    });

    lastStatus = res.status;
    try { lastData = await res.json(); } catch (_) { lastData = { raw: "non-json" }; }

    if (res.status === 401 || res.status === 403) continue;

    const hasErrors = Array.isArray(lastData?.errors) ? lastData.errors.length > 0 : Boolean(lastData?.errors);
    const hasId = Boolean(lastData?.id && String(lastData.id).length > 0);

    if (res.ok && hasId && !hasErrors) {
      return { delivered: true, status: res.status, data: lastData };
    }

    const errText = hasErrors
      ? JSON.stringify(lastData.errors)
      : (!hasId ? "প্রাপকের ফোনে OneSignal সাবস্ক্রিপশন পাওয়া যায়নি" : `HTTP ${res.status}`);
    return { delivered: false, status: res.status, data: lastData, errorText: errText };
  }

  return { delivered: false, status: lastStatus, data: lastData, errorText: "OneSignal REST API Key ভুল আছে" };
}

async function serveFirebaseBase64Image(rtdbUrl) {
  try {
    const res = await fetch(rtdbUrl);
    if (!res.ok) return new Response("Not found", { status: 404 });
    const raw = await res.json();
    if (!raw || typeof raw !== "string") return new Response("Empty image", { status: 404 });

    const cleanB64 = raw.includes("base64,") ? raw.split("base64,")[1] : raw;
    const binStr = atob(cleanB64);
    const bytes = new Uint8Array(binStr.length);
    for (let i = 0; i < binStr.length; i++) bytes[i] = binStr.charCodeAt(i);
    return new Response(bytes, {
      status: 200,
      headers: {
        "Content-Type": "image/jpeg",
        "Cache-Control": "public, max-age=3600",
        "Access-Control-Allow-Origin": "*",
      },
    });
  } catch (e) {
    return new Response("Image decode error", { status: 500 });
  }
}

function jsonResp(obj, status) {
  return new Response(JSON.stringify(obj), {
    status,
    headers: { "Content-Type": "application/json", "Access-Control-Allow-Origin": "*" },
  });
}
