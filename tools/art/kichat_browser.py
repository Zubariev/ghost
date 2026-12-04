"""Runs image prompts through the ki-chat web page, the way a person does by hand (dev tool, 2026-11-29).

Why: since 2026-11-28 the image API's default model times out when called directly (tools/art/kichat.py), while
the same request made in the chat page (DeepSeek + the Image switch) works. This script drives that page with
Playwright: it logs in with your session token, opens a chat with the Image switch on, sends the prompt (attaching
the source image for an edit), waits for the picture and saves it under art/concepts/props/<out>.

Run it from your own terminal (it needs a normal desktop system, not the Claude Code snap):
    python3 -m venv ~/.venvs/playwright                                   # once (Ubuntu: apt install python3-venv)
    ~/.venvs/playwright/bin/pip install playwright
    ~/.venvs/playwright/bin/python -m playwright install --with-deps chromium
    read -rs KI_CHAT_TOKEN && export KI_CHAT_TOKEN                        # paste the token (kept out of history)
    ~/.venvs/playwright/bin/python tools/art/kichat_browser.py --list
    ~/.venvs/playwright/bin/python tools/art/kichat_browser.py 1          # the house front
    ~/.venvs/playwright/bin/python tools/art/kichat_browser.py 7-15 19    # numbers as in PROMPTS.md
Options: --headless (no window), --temporary (temporary chats, nothing kept in your history),
--wait <minutes> (default 15), --model <id> (default deepseek-v4.1-flash),
--jobs <jobs.json> (another prompt list instead of sprint 003, e.g. tools/art/jobs/props-2026-12-04/jobs.json;
numbers are the list positions that --list prints).
The Image switch is set on in the chat request itself (the page's own switch can stay off); each request's
settings are logged to art/replaced/kichat_browser_debug/requests.log.

The token is a ki-chat browser session token (it is the login): pass it only in the environment, never write it to
a file. A replaced image is kept as <out>.prev.png. Screenshots of the page go to art/replaced/kichat_browser_debug/ (gitignored)."""
import base64, json, os, re, shutil, sys, time, urllib.parse, urllib.request

BASE = "https://ki-chat.uni-mainz.de"
ROOT = os.path.normpath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "../.."))
DEST = os.path.join(ROOT, "art/concepts/props")
JOBS = os.path.join(ROOT, "tools/art/jobs/sprint-003")
# The order PROMPTS.md numbers them in.
GROUPS = ["facade_jobs", "jobs_front_yard", "jobs_attic", "jobs_workshop", "jobs_rugs", "jobs_kitchen", "jobs_bin", "jobs_workshop_fix", "jobs_map"]
IMG_SRC = re.compile(r"/api/v1/files/([0-9a-f-]{36})/content")


def all_jobs(jobs_file=None):
    """The sprint-003 groups in PROMPTS.md order, or one jobs.json list (--jobs <file>; 2026-12-04).
    "src" and "out" are relative to art/concepts/props/ in both."""
    if jobs_file:
        return json.load(open(jobs_file if os.path.isabs(jobs_file) else os.path.join(ROOT, jobs_file)))
    jobs = []
    for g in GROUPS:
        jobs += json.load(open(os.path.join(JOBS, g + ".json")))
    return jobs


def pick(args, jobs):
    chosen = []
    for a in args:
        lo, _, hi = a.partition("-")
        for n in range(int(lo), int(hi or lo) + 1):
            if not 1 <= n <= len(jobs):
                sys.exit("no prompt %d (there are %d)" % (n, len(jobs)))
            chosen.append(n)
    return chosen


def download(token, src, out):
    """Saves one picture: a ki-chat file id, a data: URL or an http(s) URL. Prints progress (a 4-5 MB
    picture can take minutes from the server), writes to <out>.part first and retries a broken transfer."""
    out = os.path.normpath(out)
    os.makedirs(os.path.dirname(out), exist_ok=True)
    if src.startswith("data:"):
        data = base64.b64decode(src.split(",", 1)[1])
    else:
        url = src if src.startswith("http") else BASE + (src if src.startswith("/") else "/api/v1/files/%s/content" % src)
        data = None
        for attempt in range(1, 4):
            try:
                req = urllib.request.Request(url, headers={"Authorization": "Bearer " + token})
                with urllib.request.urlopen(req, timeout=120) as r:
                    total = int(r.headers.get("Content-Length") or 0)
                    chunks, got, shown = [], 0, time.time()
                    while True:
                        c = r.read(256 * 1024)
                        if not c:
                            break
                        chunks.append(c)
                        got += len(c)
                        if time.time() - shown > 3:
                            print("    downloading... %d KB%s" % (got // 1024, (" of %d KB" % (total // 1024)) if total else ""), flush=True)
                            shown = time.time()
                    data = b"".join(chunks)
                break
            except Exception as ex:
                print("    download try %d failed: %s" % (attempt, str(ex)[:150]), flush=True)
                time.sleep(5)
        if data is None:
            raise RuntimeError("could not download the picture from " + url)
    if os.path.exists(out):
        shutil.copy(out, out[:-4] + ".prev.png")
    open(out + ".part", "wb").write(data)
    os.replace(out + ".part", out)
    return len(data)


def image_ids(page):
    """Every picture now shown in the chat: a ki-chat file id where the address has one, else the
    address itself (data: or http), so a picture shown another way is still found. Avatars and icons
    (small images) are left out."""
    srcs = page.eval_on_selector_all("img", "els => els.filter(e => (e.naturalWidth || 0) >= 256 || /\\/api\\/v1\\/files\\//.test(e.getAttribute('src') || '')).map(e => e.getAttribute('src') || '')")
    found = []
    for s in srcs:
        m = IMG_SRC.search(s)
        if m:
            found.append(m.group(1))
        elif s.startswith("data:image") or s.startswith("http") or s.startswith("blob:"):
            found.append(s)
    return found


def force_image_switch(ctx, debug_dir):
    """Turns the Image switch on in every chat request the page sends (this ki-chat ignores the
    ?image-generation= address option), and logs what each request carried (no prompt, no token)."""
    log = os.path.join(debug_dir, "requests.log")

    def handle(route):
        req = route.request
        try:
            body = json.loads(req.post_data or "{}")
        except ValueError:
            return route.continue_()
        before = dict(body.get("features") or {})
        body["features"] = dict(before, image_generation=True)
        with open(log, "a") as f:
            f.write(json.dumps({"time": time.strftime("%H:%M:%S"), "model": body.get("model"), "features_sent_by_page": before,
                "tool_ids": body.get("tool_ids"), "keys": sorted(body)}) + "\n")
        route.continue_(post_data=json.dumps(body))

    ctx.route("**/api/chat/completions", handle)


def run_one(page, token, n, job, opts, debug_dir):
    params = {"model": opts["model"], "image-generation": "true"}
    if opts["temporary"]:
        params["temporary-chat"] = "true"
    src = job.get("src")
    if not src:
        params["q"] = job["prompt"]   # the page sends a ?q= prompt by itself
    url = BASE + "/?" + urllib.parse.urlencode(params)
    for attempt in range(1, 4):   # the page sometimes fails to load its interface settings: reload it
        page.goto(url, wait_until="domcontentloaded")
        try:
            page.locator("#chat-input").wait_for(state="visible", timeout=60000)   # the page keeps a live connection: never "idle"
            break
        except Exception:
            if attempt == 3:
                raise
            print("  %d the chat page did not load (try %d of 3), reloading..." % (n, attempt), flush=True)
            page.wait_for_timeout(10000)
    page.wait_for_timeout(2000)
    page.keyboard.press("Escape")   # closes a "what's new" dialog if one opens
    before = set(image_ids(page))
    if src:
        page.locator("input[type=file]").first.set_input_files(os.path.join(DEST, src))
        for _ in range(12):   # the upload: wait until its preview shows (up to 60 s), so it is never taken for the result
            page.wait_for_timeout(5000)
            if set(image_ids(page)) - before:
                break
        page.wait_for_timeout(2000)
        before = set(image_ids(page))   # the uploaded source counts as already there
        box = page.locator("#chat-input")
        box.click()
        page.keyboard.insert_text("Edit the attached image. " + job["prompt"])
        page.keyboard.press("Enter")
    print("  %d sent, waiting (up to %d min)..." % (n, opts["wait"]), flush=True)
    sent = time.time()
    shot_taken = False
    deadline = sent + opts["wait"] * 60
    while time.time() < deadline:
        page.wait_for_timeout(2000)   # look every 2 s from the moment the prompt is sent
        if not shot_taken and time.time() - sent > 20:
            page.screenshot(path=os.path.join(debug_dir, "prompt_%d_sent.png" % n), full_page=True)   # what the page looked like
            shot_taken = True
        new = [i for i in image_ids(page) if i not in before and not i.startswith("blob:")]
        if new:
            print("  %d picture shown after %d s" % (n, time.time() - sent), flush=True)
            out = os.path.normpath(os.path.join(DEST, job["out"]))
            print("  %d picture found, saving to %s" % (n, os.path.relpath(out, ROOT)), flush=True)
            size = download(token, new[-1], out)
            print("made %d %s (%d KB)" % (n, os.path.relpath(out, ROOT), size // 1024), flush=True)
            return True
    shot = os.path.join(debug_dir, "prompt_%d.png" % n)
    page.screenshot(path=shot, full_page=True)
    print("failed %d %s: no picture after %d min; page saved to %s" % (n, job["out"], opts["wait"], shot), flush=True)
    return False


def main():
    args = sys.argv[1:]
    opts = {"headless": "--headless" in args, "temporary": "--temporary" in args, "wait": 15, "model": "deepseek-v4.1-flash"}
    for flag in ("--wait", "--model", "--jobs"):
        if flag in args:
            i = args.index(flag)
            if i + 1 >= len(args):
                sys.exit("%s needs a value after it, on the same line (e.g. --jobs tools/art/jobs/props-2026-12-04/jobs.json 2)" % flag)
            opts[flag[2:]] = int(args[i + 1]) if flag == "--wait" else args[i + 1]
            del args[i:i + 2]
    args = [a for a in args if not a.startswith("--") or a == "--list"]
    jobs = all_jobs(opts.get("jobs"))
    if not args or args == ["--list"]:
        for n, j in enumerate(jobs, 1):
            done = "done" if os.path.exists(os.path.join(DEST, j["out"])) else ""
            print("%2d  %-4s %-52s %-8s %s" % (n, j.get("n", ""), j["out"], "edit" if j.get("src") else "", done))
        return
    token = os.environ.get("KI_CHAT_TOKEN") or sys.exit("set KI_CHAT_TOKEN (your ki-chat session token)")
    from playwright.sync_api import sync_playwright
    debug_dir = os.path.join(ROOT, "art/replaced/kichat_browser_debug")   # gitignored; readable from the Claude Code snap
    os.makedirs(debug_dir, exist_ok=True)
    ok = 0
    chosen = pick(args, jobs)
    with sync_playwright() as p:
        browser = p.chromium.launch(headless=opts["headless"])
        ctx = browser.new_context(viewport={"width": 1400, "height": 1000})
        ctx.add_cookies([{"name": "token", "value": token, "url": BASE}])
        ctx.add_init_script("window.localStorage.setItem('token', %s)" % json.dumps(token))
        force_image_switch(ctx, debug_dir)
        page = ctx.new_page()
        for n in chosen:
            try:
                ok += run_one(page, token, n, jobs[n - 1], opts, debug_dir)
            except Exception as ex:   # one broken prompt should not stop the rest
                shot = os.path.join(debug_dir, "prompt_%d_error.png" % n)
                try:
                    page.screenshot(path=shot, full_page=True)
                except Exception:
                    shot = "(no screenshot)"
                print("failed %d %s: %s; page saved to %s" % (n, jobs[n - 1]["out"], str(ex)[:200], shot), flush=True)
        browser.close()
    print("%d of %d made" % (ok, len(chosen)))


if __name__ == "__main__":
    main()
