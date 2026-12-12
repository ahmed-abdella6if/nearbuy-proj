// Supabase Edge Function: detect-ingredients
//
// Replaces the old Render /predict server. The NearBuy app sends a food photo
// (base64); Claude names the grocery ingredients in it; the app then matches
// each name against the "Products" table.
//
// Needs the secret ANTHROPIC_API_KEY (Supabase dashboard → Edge Functions → Secrets).
// Called with the signed-in user's token (verify_jwt), so only app users can use it.

import Anthropic from "npm:@anthropic-ai/sdk";

let cachedClient: Anthropic | null = null;
function getClient(): Anthropic | null {
  // Read per request so a newly added secret is picked up without a redeploy.
  const apiKey = Deno.env.get("ANTHROPIC_API_KEY");
  if (!apiKey) return null;
  if (!cachedClient) cachedClient = new Anthropic({ apiKey });
  return cachedClient;
}

const ALLOWED_TYPES = ["image/jpeg", "image/png", "image/webp", "image/gif"] as const;
type ImageType = (typeof ALLOWED_TYPES)[number];
const MAX_BASE64_CHARS = 7_000_000; // ≈ 5 MB image (Claude's per-image limit)

const corsHeaders = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers": "authorization, x-client-info, apikey, content-type",
  "Access-Control-Allow-Methods": "POST, OPTIONS",
};

function json(body: unknown, status = 200) {
  return new Response(JSON.stringify(body), {
    status,
    headers: { ...corsHeaders, "Content-Type": "application/json" },
  });
}

const PROMPT = `You help a grocery delivery app. Look at the photo and list the grocery ingredients a shopper would buy for it.
- If it shows raw groceries, list what you see.
- If it shows a cooked dish, list the main ingredients needed to make it.
Write each ingredient as a short, generic English supermarket name in lowercase, 1-2 words, singular where natural (e.g. "tomato", "onion", "rice", "chicken", "olive oil"). No brands, quantities or descriptions. At most 15 items, most important first.
If the photo has no food or groceries in it, return an empty list.`;

Deno.serve(async (req) => {
  if (req.method === "OPTIONS") return new Response("ok", { headers: corsHeaders });
  if (req.method !== "POST") return json({ error: "Use POST" }, 405);

  let image: string;
  let mediaType: string;
  try {
    const body = await req.json();
    image = String(body.image ?? "").replace(/^data:[^,]+,/, "").replace(/\s/g, "");
    mediaType = String(body.media_type ?? "image/jpeg").toLowerCase();
  } catch {
    return json({ error: "Body must be JSON: { image, media_type }" }, 400);
  }

  if (!image) return json({ error: "No image sent" }, 400);
  if (image.length > MAX_BASE64_CHARS) return json({ error: "Image is too large (max 5 MB)" }, 413);
  if (!ALLOWED_TYPES.includes(mediaType as ImageType)) {
    return json({ error: `Unsupported image type ${mediaType}` }, 415);
  }

  const client = getClient();
  if (!client) {
    console.error("ANTHROPIC_API_KEY secret is not set");
    return json({ error: "AI service is not configured yet" }, 503);
  }

  try {
    const response = await client.beta.messages.create({
      model: "claude-opus-5-5",
      max_tokens: 8000,
      betas: ["server-side-fallback-2026-07-01"],
      fallbacks: "default",
      output_config: {
        effort: "low",
        format: {
          type: "json_schema",
          schema: {
            type: "object",
            properties: {
              ingredients: { type: "array", items: { type: "string" } },
            },
            required: ["ingredients"],
            additionalProperties: false,
          },
        },
      },
      messages: [
        {
          role: "user",
          content: [
            {
              type: "image",
              source: { type: "base64", media_type: mediaType as ImageType, data: image },
            },
            { type: "text", text: PROMPT },
          ],
        },
      ],
    });

    if (response.stop_reason === "refusal") {
      return json({ error: "The image could not be analyzed." }, 422);
    }

    const text = response.content
      .filter((b) => b.type === "text")
      .map((b) => (b as { text: string }).text)
      .join("");
    const parsed = JSON.parse(text) as { ingredients?: unknown };
    const ingredients = Array.isArray(parsed.ingredients)
      ? [...new Set(parsed.ingredients.map((s) => String(s).trim().toLowerCase()).filter(Boolean))].slice(0, 15)
      : [];

    return json({ ingredients });
  } catch (error) {
    if (error instanceof Anthropic.AuthenticationError) {
      console.error("ANTHROPIC_API_KEY is missing or invalid");
      return json({ error: "AI service is not configured" }, 500);
    } else if (error instanceof Anthropic.RateLimitError) {
      return json({ error: "AI service is busy, try again in a minute" }, 429);
    } else if (error instanceof Anthropic.BadRequestError) {
      console.error("Bad request:", error.message);
      return json({ error: "The image could not be read" }, 400);
    } else if (error instanceof Anthropic.APIError) {
      console.error(`API error ${error.status}:`, error.message);
      return json({ error: "AI service error" }, 502);
    } else if (error instanceof SyntaxError) {
      console.error("Could not parse model output");
      return json({ error: "AI returned an unexpected answer" }, 502);
    }
    console.error(error);
    return json({ error: "Unexpected error" }, 500);
  }
});
