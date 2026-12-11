export async function askModel({ baseUrl, apiKey, title, description }) {
  const url = `${baseUrl.replace(/\\/$/, "")}/v1/chat/completions`;
  const headers = { "content-type": "application/json" };
  if (apiKey) headers.authorization = `Bearer ${apiKey}`;
  const response = await fetch(url, {
    method: "POST",
    headers,
    body: JSON.stringify({
      model: "default",
      temperature: 0.2,
      messages: [
        {
          role: "system",
          content: [
            "You are a software delivery agent. Return ONLY valid JSON.",
            "Schema: {summary:string, files:[{path:string, content:string}]}",
            "Create useful project files for the user's task.",
            "Do not include shell commands, secrets, or instructions to execute code.",
            "Paths must be relative, must not contain .., and files must be text."
          ].join(" ")
        },
        { role: "user", content: `Task: ${title}\\n\\nRequirements:\\n${description}` }
      ]
    })
  });
  const raw = await response.text();
  if (!response.ok) throw new Error(`Model HTTP ${response.status}: ${raw.slice(0, 1200)}`);
  let envelope;
  try { envelope = JSON.parse(raw); } catch { throw new Error(`Model returned non-JSON HTTP body: ${raw.slice(0, 800)}`); }
  const content = envelope.choices?.[0]?.message?.content ?? envelope.output ?? envelope.content;
  if (typeof content !== "string") throw new Error("Unrecognized model response. Edit worker/model_client.mjs for this API contract.");
  const cleaned = content.replace(/^```(?:json)?\\s*/i, "").replace(/\\s*```$/, "");
  let result;
  try { result = JSON.parse(cleaned); }
  catch {
    const match = cleaned.match(/\\{[\\s\\S]*\\}/);
    if (!match) throw new Error("Model response did not contain the expected JSON object.");
    result = JSON.parse(match[0]);
  }
  if (!Array.isArray(result.files)) throw new Error("Model JSON must include files array.");
  return result;
}
