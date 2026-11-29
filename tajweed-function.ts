// دالة Supabase Edge Function باسم: tajweed
// للمالك فقط: تستقبل تسجيل صوتك + كلمات الآية، وترجع ملاحظات التجويد من نموذج Gemini.
// الإعداد: Supabase → Edge Functions → Deploy a new function → الاسم tajweed → الصق هذا الملف
//          Project Settings → Edge Functions → Secrets:  GEMINI_API_KEY = <مفتاحك من aistudio.google.com>
//          (اختياري) GEMINI_MODEL = gemini-2.5-flash
import { createClient } from "https://esm.sh/@supabase/supabase-js@2";

const cors = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers": "authorization, x-client-info, apikey, content-type",
  "Access-Control-Allow-Methods": "POST, OPTIONS",
};
const json = (o: unknown, status = 200) =>
  new Response(JSON.stringify(o), { status, headers: { ...cors, "Content-Type": "application/json" } });

Deno.serve(async (req) => {
  if (req.method === "OPTIONS") return new Response("ok", { headers: cors });
  if (req.method !== "POST") return json({ error: "POST only" }, 405);
  try {
    // 1) التحقق من أن المتصل هو المالك
    const token = (req.headers.get("Authorization") || "").replace(/^Bearer\s+/i, "");
    const admin = createClient(Deno.env.get("SUPABASE_URL")!, Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!);
    const { data: u } = await admin.auth.getUser(token);
    const email = u?.user?.email;
    if (!email) return json({ error: "غير مسجّل" }, 401);
    const { data: st } = await admin.from("staff").select("role").eq("email", email).maybeSingle();
    if (st?.role !== "owner") return json({ error: "للمالك فقط" }, 403);

    // 2) قراءة الطلب
    const b = await req.json();
    const words: string[] = Array.isArray(b.words) ? b.words.slice(0, 120).map(String) : [];
    const audio: string = String(b.audio || "");
    if (!words.length || !audio) return json({ error: "بيانات ناقصة" }, 400);
    if (audio.length > 14_000_000) return json({ error: "التسجيل طويل جدًا" }, 413);
    const key = Deno.env.get("GEMINI_API_KEY");
    if (!key) return json({ error: "لم يُضبط GEMINI_API_KEY في أسرار Supabase" }, 500);
    const model = Deno.env.get("GEMINI_MODEL") || "gemini-2.5-flash";

    // 3) طلب التحليل
    const numbered = words.map((w, i) => `${i}: ${w}`).join("\n");
    const prompt =
`أنت معلّم تجويد متخصص. استمع إلى التلاوة المرفقة وقارنها بنص الآيات التالية (سورة ${b.surah} من الآية ${b.ayah}، الكلمات مرقّمة من الصفر):
${numbered}

المطلوب: حدّد فقط ما تسمعه فعلًا من أخطاء في أحكام التجويد (المدود ومقدارها، الغنة، الإخفاء، الإدغام، الإقلاب، القلقلة، التفخيم والترقيق، الوقف والابتداء، صفات الحروف ومخارجها) أو في ألفاظ الكلمات وحركاتها.
- لا تخترع أخطاء. إن لم تكن متأكدًا فاذكرها بدرجة "تنبيه" لا "خطأ"، وإن كانت التلاوة سليمة فأرجع قائمة فارغة.
- word_index هو رقم الكلمة من القائمة أعلاه.
أرجع JSON فقط بهذا الشكل:
{"summary":"جملة قصيرة بالعربية","score":0-100,"items":[{"word_index":0,"word":"الكلمة","rule":"اسم الحكم","note":"ما الخطأ وكيف يُصحَّح","severity":"خطأ أو تنبيه"}]}`;

    const r = await fetch(
      `https://generativelanguage.googleapis.com/v1beta/models/${model}:generateContent?key=${key}`,
      {
        method: "POST",
        headers: { "Content-Type": "application/json" },
        body: JSON.stringify({
          contents: [{ parts: [{ text: prompt }, { inline_data: { mime_type: b.mime || "audio/wav", data: audio } }] }],
          generationConfig: { responseMimeType: "application/json", temperature: 0.2 },
        }),
      },
    );
    if (!r.ok) return json({ error: "خدمة التحليل رفضت الطلب (" + r.status + ")" }, 502);
    const g = await r.json();
    const txt = g?.candidates?.[0]?.content?.parts?.map((p: { text?: string }) => p.text || "").join("") || "";
    let out;
    try { out = JSON.parse(txt.replace(/^```json\s*|```$/g, "")); } catch { return json({ error: "تعذّر فهم ردّ الخدمة" }, 502); }
    if (!Array.isArray(out.items)) out.items = [];
    out.items = out.items.filter((x: { word_index?: number }) => Number.isInteger(x?.word_index) && x.word_index! >= 0 && x.word_index! < words.length);
    return json(out);
  } catch (e) {
    return json({ error: String((e as Error)?.message || e) }, 500);
  }
});
