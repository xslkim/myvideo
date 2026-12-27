import asyncio
import json
import os
import random
import shutil

ART_DIR = r"C:\Users\xsl\.gemini\antigravity\brain\3a5c7e83-6749-4445-8b08-9c5323ac880b"

SCHEMA = {
    "type": "object",
    "properties": {
        "ok": {"type": "boolean"},
        "path": {"type": "string"},
        "error": {"type": "string"},
    },
    "required": ["ok", "path", "error"],
}

spec_path = args["spec_path"]
concurrency = int(args.get("concurrency", 3))

with open(spec_path, "r", encoding="utf-8") as f:
    shots = json.load(f)

sem = asyncio.Semaphore(concurrency)
done_events = {s["id"]: asyncio.Event() for s in shots}


async def gen_single_frame(image_name: str, dst_path: str, prompt_text: str, ref_paths: list) -> str:
    art_mirror = os.path.join(ART_DIR, f"{image_name}_ready.jpg")
    if os.path.exists(dst_path) and os.path.getsize(dst_path) > 50_000:
        if not os.path.exists(art_mirror):
            shutil.copy2(dst_path, art_mirror)
        log(f"[SKIP existing] {image_name} -> {dst_path}")
        return art_mirror

    valid_refs = [p for p in ref_paths if p and os.path.exists(p)][:3]
    if valid_refs:
        refs_lines = "\n".join(f"   - `{p}`" for p in valid_refs)
        refs_block = f"2. Pass ONLY these reference image path(s) in `ImagePaths` (at most 3):\n{refs_lines}\n"
    else:
        refs_block = "2. Do not pass any `ImagePaths` (generate from text prompt).\n"

    full_prompt = (
        f"Generate EXACTLY ONE 16:9 widescreen image using `generate_image` with ImageName `{image_name}`.\n"
        f"STRICT RULES:\n"
        f"1. Call `generate_image` ONCE only. NEVER perform a second edit or refinement pass!\n"
        f"{refs_block}"
        f"3. Visual brief (MUST be 16:9 widescreen full-bleed single frame, NO split panels, NO black bars, NO text, NO watermarks):\n"
        f"   {prompt_text}\n"
        f"4. Immediately call `finish`:\n"
        f"   - If `generate_image` succeeded: `ok: true`, `path: \"<exact saved absolute path>\"`, `error: \"\"`.\n"
        f"   - If `generate_image` failed (such as HTTP 503): do NOT retry inside your turn; immediately call `finish` with `ok: false`, `path: \"\"`, `error: \"<error>\"`."
    )

    for attempt in range(1, 14):
        async with sem:
            await asyncio.sleep(random.uniform(0.5, 2.5))
            res = await agent(
                full_prompt,
                schema=SCHEMA,
                role=f"Gen {image_name} (#{attempt})",
                type_name="image-generator",
                model="flash",
            )
        if res.get("ok") and res.get("path") and os.path.exists(res["path"]):
            os.makedirs(os.path.dirname(dst_path), exist_ok=True)
            shutil.copy2(res["path"], dst_path)
            if os.path.abspath(res["path"]).lower() != os.path.abspath(art_mirror).lower():
                shutil.copy2(res["path"], art_mirror)
            log(f"[OK] {image_name} (attempt {attempt}) -> {dst_path}")
            return art_mirror

        err = res.get("error", "unknown error")
        wait_s = min(45, 7 * attempt + random.uniform(1.0, 5.0))
        log(f"[RETRY {attempt}/13] {image_name} hit error ({err[:90]}), sleeping {wait_s:.1f}s...")
        await asyncio.sleep(wait_s)

    raise RuntimeError(f"Failed to generate {image_name} after 13 attempts")


async def run_shot(shot: dict):
    sid = shot["id"]
    dep = shot.get("depends_on")
    if dep and dep in done_events:
        await done_events[dep].wait()
    try:
        if shot.get("copy_first_from") and os.path.exists(shot["copy_first_from"]):
            os.makedirs(os.path.dirname(shot["first_dst"]), exist_ok=True)
            shutil.copy2(shot["copy_first_from"], shot["first_dst"])

        first_art = await gen_single_frame(
            image_name=f"{sid}_first",
            dst_path=shot["first_dst"],
            prompt_text=shot["first_prompt"],
            ref_paths=shot.get("first_refs", []),
        )

        if shot.get("last_mode") == "grayscale_copy":
            last_dst = shot["last_dst"]
            last_art = os.path.join(ART_DIR, f"{sid}_last_ready.jpg")
            if os.path.exists(last_dst) and os.path.getsize(last_dst) > 50_000:
                if not os.path.exists(last_art):
                    shutil.copy2(last_dst, last_art)
                return {"id": sid, "first": shot["first_dst"], "last": last_dst}
            try:
                from PIL import Image, ImageOps
                im = Image.open(first_art).convert("L")
                im = ImageOps.autocontrast(im, cutoff=1).convert("RGB")
                os.makedirs(os.path.dirname(last_dst), exist_ok=True)
                im.save(last_dst, quality=95)
                shutil.copy2(last_dst, last_art)
                log(f"[OK grayscale lock] {sid}_last -> {last_dst}")
                return {"id": sid, "first": shot["first_dst"], "last": last_dst}
            except Exception as e:
                log(f"PIL grayscale not installed ({e}), using Nano Banana monochrome pass")

        last_refs = [first_art] + shot.get("last_extra_refs", [])
        await gen_single_frame(
            image_name=f"{sid}_last",
            dst_path=shot["last_dst"],
            prompt_text=shot["last_prompt"],
            ref_paths=last_refs[:3],
        )
        return {"id": sid, "first": shot["first_dst"], "last": shot["last_dst"]}
    finally:
        done_events[sid].set()


phase(args.get("phase_name", "Generate Storyboard Keyframes"))
results = await parallel(shots, run_shot)
print(f"COMPLETED {len(results)} shots ({len(results)*2} frames)")
