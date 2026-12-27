import asyncio
import json
import os
import random
import shutil

REPO_ROOT = WORKSPACES[0] if WORKSPACES else os.getcwd()

SCHEMA = {
    "type": "object",
    "properties": {
        "ok": {"type": "boolean"},
        "path": {"type": "string"},
        "error": {"type": "string"},
    },
    "required": ["ok", "path", "error"],
}

spec_rel = args.get("spec_path", "prompts_and_plans/chars_wave1_20.json")
spec_path = spec_rel if os.path.isabs(spec_rel) else os.path.join(REPO_ROOT, spec_rel)
concurrency = int(args.get("concurrency", 3))

with open(spec_path, "r", encoding="utf-8") as f:
    items = json.load(f)

sem = asyncio.Semaphore(concurrency)


async def gen_item(item: dict):
    cid = item["id"]
    rel_dst = item["dst"].replace("\\", "/")
    dst_path = rel_dst if os.path.isabs(rel_dst) else os.path.join(REPO_ROOT, *rel_dst.split("/"))
    if os.path.exists(dst_path) and os.path.getsize(dst_path) > 50_000:
        log(f"[SKIP existing] {cid} -> {dst_path}")
        return dst_path

    full_prompt = (
        f"Generate EXACTLY ONE 16:9 widescreen character design image using `generate_image` with ImageName `{cid}`.\n"
        f"STRICT RULES:\n"
        f"1. Call `generate_image` ONCE only. NEVER perform a second edit or refinement pass!\n"
        f"2. Do not pass any `ImagePaths` (generate fresh from text prompt).\n"
        f"3. Visual brief (MUST be 16:9 widescreen full-bleed single frame, NO split panels, NO text, NO labels, NO watermarks):\n"
        f"   {item['prompt']}\n"
        f"4. Immediately call `finish`:\n"
        f"   - If `generate_image` succeeded: `ok: true`, `path: \"<exact saved absolute path>\"`, `error: \"\"`.\n"
        f"   - If `generate_image` failed (such as HTTP 503): do NOT retry inside your turn; immediately call `finish` with `ok: false`, `path: \"\"`, `error: \"<error>\"`."
    )

    for attempt in range(1, 15):
        async with sem:
            await asyncio.sleep(random.uniform(0.5, 2.5))
            res = await agent(
                full_prompt,
                schema=SCHEMA,
                role=f"Char {cid} (#{attempt})",
                type_name="image-generator",
                model="flash",
            )
        if res.get("ok") and res.get("path") and os.path.exists(res["path"]):
            os.makedirs(os.path.dirname(dst_path), exist_ok=True)
            shutil.copy2(res["path"], dst_path)
            log(f"[OK] {cid} (attempt {attempt}) -> {dst_path}")
            return dst_path

        err = res.get("error", "unknown error")
        wait_s = min(45, 7 * attempt + random.uniform(1.0, 5.0))
        log(f"[RETRY {attempt}/14] {cid} hit error ({err[:90]}), sleeping {wait_s:.1f}s...")
        await asyncio.sleep(wait_s)

    raise RuntimeError(f"Failed to generate {cid} after 14 attempts")


phase(args.get("phase_name", "Generate Character Candidates"))
results = await parallel(items, gen_item)
print(f"COMPLETED {len(results)} character candidates")
