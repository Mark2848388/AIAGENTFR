import fs from "node:fs/promises";
import path from "node:path";
import os from "node:os";
import { createClient } from "@supabase/supabase-js";
import archiver from "archiver";
import { createWriteStream } from "node:fs";
import { askModel } from "./model_client.mjs";

const required = ["SUPABASE_URL", "SUPABASE_SERVICE_ROLE_KEY", "MODEL_BASE_URL"];
for (const key of required) if (!process.env[key]) throw new Error(`Missing env ${key}`);
const db = createClient(process.env.SUPABASE_URL, process.env.SUPABASE_SERVICE_ROLE_KEY, {
  auth: { persistSession: false, autoRefreshToken: false }
});

async function claim() {
  const { data, error } = await db.rpc("claim_agent_task");
  if (error) throw error;
  return Array.isArray(data) ? data[0] : data;
}
async function update(id, values) {
  const { error } = await db.from("agent_tasks").update({ ...values, updated_at: new Date().toISOString() }).eq("id", id);
  if (error) throw error;
}
function safePath(p) {
  if (typeof p !== "string" || !p.trim() || path.isAbsolute(p)) throw new Error("Invalid output file path");
  const normalized = path.posix.normalize(p.replaceAll("\\\\", "/"));
  if (normalized === ".." || normalized.startsWith("../") || normalized.includes("/../")) throw new Error("Unsafe output path");
  return normalized;
}
async function makeZip(files, taskId) {
  const dir = await fs.mkdtemp(path.join(os.tmpdir(), "agent-city-"));
  for (const file of files) {
    const p = safePath(file.path);
    const target = path.join(dir, p);
    await fs.mkdir(path.dirname(target), { recursive: true });
    await fs.writeFile(target, String(file.content ?? ""), "utf8");
  }
  const zipPath = path.join(process.cwd(), `agent-city-${taskId}.zip`);
  await new Promise((resolve, reject) => {
    const output = createWriteStream(zipPath);
    const archive = archiver("zip", { zlib: { level: 8 } });
    output.on("close", resolve);
    archive.on("error", reject);
    archive.pipe(output);
    archive.directory(dir, false);
    archive.finalize();
  });
  return { dir, zipPath };
}
async function publishFiles(files, task) {
  const repo = process.env.TARGET_REPOSITORY;
  const token = process.env.GH_PUBLISH_TOKEN;
  if (!repo || !token) return { published: false, reason: "GitHub publishing is not configured" };
  const [owner, name] = repo.split("/");
  if (!owner || !name) throw new Error("TARGET_REPOSITORY must be owner/repo");
  const headers = {
    authorization: `Bearer ${token}`,
    accept: "application/vnd.github+json",
    "x-github-api-version": "2022-11-28",
    "content-type": "application/json"
  };
  const base = `https://api.github.com/repos/${owner}/${name}`;
  const metaRes = await fetch(base, { headers });
  if (!metaRes.ok) throw new Error(`GitHub repo check failed: ${metaRes.status} ${await metaRes.text()}`);
  const meta = await metaRes.json();
  const branch = meta.default_branch || "main";
  const refRes = await fetch(`${base}/git/ref/heads/${encodeURIComponent(branch)}`, { headers });
  if (!refRes.ok) throw new Error(`GitHub branch lookup failed: ${refRes.status} ${await refRes.text()}`);
  const ref = await refRes.json();
  const commitRes = await fetch(`${base}/git/commits/${ref.object.sha}`, { headers });
  const commit = await commitRes.json();
  const tree = [];
  for (const file of files) {
    const p = safePath(file.path);
    const blobRes = await fetch(`${base}/git/blobs`, {
      method: "POST", headers,
      body: JSON.stringify({ content: String(file.content ?? ""), encoding: "utf-8" })
    });
    if (!blobRes.ok) throw new Error(`GitHub blob create failed: ${await blobRes.text()}`);
    const blob = await blobRes.json();
    tree.push({ path: `agent-city-output/${task.id}/${p}`, mode: "100644", type: "blob", sha: blob.sha });
  }
  const treeRes = await fetch(`${base}/git/trees`, {
    method: "POST", headers,
    body: JSON.stringify({ base_tree: commit.tree.sha, tree })
  });
  if (!treeRes.ok) throw new Error(`GitHub tree create failed: ${await treeRes.text()}`);
  const newTree = await treeRes.json();
  const newCommitRes = await fetch(`${base}/git/commits`, {
    method: "POST", headers,
    body: JSON.stringify({ message: `Agent City: ${task.title}`, tree: newTree.sha, parents: [ref.object.sha] })
  });
  if (!newCommitRes.ok) throw new Error(`GitHub commit create failed: ${await newCommitRes.text()}`);
  const newCommit = await newCommitRes.json();
  const updateRef = await fetch(`${base}/git/refs/heads/${encodeURIComponent(branch)}`, {
    method: "PATCH", headers,
    body: JSON.stringify({ sha: newCommit.sha })
  });
  if (!updateRef.ok) throw new Error(`GitHub ref update failed: ${await updateRef.text()}`);
  return { published: true, repository: repo, branch, commit: newCommit.sha };
}

const task = await claim();
if (!task) {
  console.log("No queued tasks.");
  process.exit(0);
}
console.log(`Working on ${task.id}: ${task.title}`);
try {
  const result = await askModel({
    baseUrl: process.env.MODEL_BASE_URL,
    apiKey: process.env.MODEL_API_KEY,
    title: task.title,
    description: task.description
  });
  const files = result.files.map(f => ({ path: safePath(f.path), content: String(f.content ?? "") }));
  if (!files.length) throw new Error("The model returned no files.");
  const { zipPath } = await makeZip(files, task.id);
  const publishing = await publishFiles(files, task);
  await update(task.id, {
    status: "completed",
    result: `${result.summary || "Task completed"}\\n${publishing.published ? `Published to ${publishing.repository}/${publishing.branch}` : publishing.reason}\\nZIP: ${path.basename(zipPath)}`,
    output_files: files.map(f => ({ path: f.path })),
    finished_at: new Date().toISOString(),
    locked_at: null
  });
  console.log(`Completed ${task.id}; ZIP: ${zipPath}`);
} catch (error) {
  console.error(error);
  await update(task.id, {
    status: "failed",
    error: String(error?.stack || error).slice(0, 8000),
    result: `Ошибка выполнения: ${String(error?.message || error)}`,
    finished_at: new Date().toISOString(),
    locked_at: null
  });
  process.exitCode = 1;
}
