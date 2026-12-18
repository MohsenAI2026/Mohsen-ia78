const corsHeaders = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Methods": "POST, OPTIONS",
  "Access-Control-Allow-Headers": "Content-Type, Authorization",
  "Content-Type": "application/json; charset=utf-8",
};

function json(data, status = 200) {
  return new Response(JSON.stringify(data), { status, headers: corsHeaders });
}

export default {
  async fetch(request, env) {
    const url = new URL(request.url);
    if (request.method === "OPTIONS") return new Response(null, { headers: corsHeaders });
    if (url.pathname === "/health" && request.method === "GET") {
      return json({ ok: true, service: "MOHSEN AI API" });
    }
    if (url.pathname !== "/chat" || request.method !== "POST") {
      return json({ error: "مسیر درخواست معتبر نیست." }, 404);
    }

    // Configure a strong APP_ACCESS_TOKEN secret before public deployment.
    if (!env.APP_ACCESS_TOKEN) {
      return json({ error: "سرور هنوز پیکربندی و ایمن‌سازی نشده است." }, 503);
    }
    const auth = request.headers.get("Authorization") || "";
    if (auth !== `Bearer ${env.APP_ACCESS_TOKEN}`) {
      return json({ error: "دسترسی غیرمجاز است." }, 401);
    }

    let body;
    try { body = await request.json(); }
    catch { return json({ error: "بدنه درخواست معتبر نیست." }, 400); }

    const provider = body.provider;
    const message = String(body.message || "").trim();
    if (!message) return json({ error: "متن پیام خالی است." }, 400);
    if (message.length > 12000) return json({ error: "پیام بیش از حد طولانی است." }, 413);

    try {
      let reply = "";
      if (provider === "openai") {
        if (!env.OPENAI_API_KEY) return json({ error: "کلید OpenAI روی سرور تنظیم نشده است." }, 503);
        const r = await fetch("https://api.openai.com/v1/chat/completions", {
          method: "POST",
          headers: { "Authorization": `Bearer ${env.OPENAI_API_KEY}`, "Content-Type": "application/json" },
          body: JSON.stringify({
            model: env.OPENAI_MODEL || "gpt-4o-mini",
            messages: [{ role: "user", content: message }],
          }),
        });
        const d = await r.json();
        if (!r.ok) return json({ error: d.error?.message || "خطای سرویس OpenAI" }, r.status);
        reply = d.choices?.[0]?.message?.content || "";
      } else if (provider === "gemini") {
        if (!env.GEMINI_API_KEY) return json({ error: "کلید Gemini روی سرور تنظیم نشده است." }, 503);
        const model = env.GEMINI_MODEL || "gemini-2.0-flash";
        const r = await fetch(`https://generativelanguage.googleapis.com/v1beta/models/${model}:generateContent?key=${env.GEMINI_API_KEY}`, {
          method: "POST",
          headers: { "Content-Type": "application/json" },
          body: JSON.stringify({ contents: [{ parts: [{ text: message }] }] }),
        });
        const d = await r.json();
        if (!r.ok) return json({ error: d.error?.message || "خطای سرویس Gemini" }, r.status);
        reply = d.candidates?.[0]?.content?.parts?.map(p => p.text || "").join("") || "";
      } else if (provider === "claude") {
        if (!env.ANTHROPIC_API_KEY) return json({ error: "کلید Claude روی سرور تنظیم نشده است." }, 503);
        const r = await fetch("https://api.anthropic.com/v1/messages", {
          method: "POST",
          headers: {
            "x-api-key": env.ANTHROPIC_API_KEY,
            "anthropic-version": "2023-06-01",
            "Content-Type": "application/json",
          },
          body: JSON.stringify({
            model: env.CLAUDE_MODEL || "claude-3-5-haiku-latest",
            max_tokens: 1200,
            messages: [{ role: "user", content: message }],
          }),
        });
        const d = await r.json();
        if (!r.ok) return json({ error: d.error?.message || "خطای سرویس Claude" }, r.status);
        reply = d.content?.filter(x => x.type === "text").map(x => x.text).join("") || "";
      } else {
        return json({ error: "مدل انتخاب‌شده پشتیبانی نمی‌شود." }, 400);
      }
      return json({ reply });
    } catch (error) {
      return json({ error: "ارتباط با سرویس هوش مصنوعی ناموفق بود." }, 502);
    }
  },
};
