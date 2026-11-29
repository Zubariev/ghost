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
--wait <minutes> (default 15), --model <id> (default deepseek-v4.1-flash).
The Image switch is set on in the chat request itself (the page's own switch can stay off); each request's
settings are logged to art/replaced/kichat_browser_debug/requests.log.

The token is a ki-chat browser session token (it is the login): pass it only in the environment, never write it to
a file. A replaced image is kept as <out>.prev.png. Screenshots of the page go to art/replaced/kichat_browser_debug/ (gitignored)."""
import json, os, re, shutil, sys, time, urllib.parse, urllib.request

BASE = "https://ki-chat.uni-mainz.de"
ROOT = os.path.normpath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "../.."))
DEST = os.path.join(ROOT, "art/concepts/props")
JOBS = os.path.join(ROOT, "tools/art/jobs/sprint-003")
# The order PROMPTS.md numbers them in.
GROUPS = ["facade_jobs", "jobs_front_yard", "jobs_attic", "jobs_workshop", "jobs_rugs", "jobs_kitchen", "jobs_bin", "jobs_workshop_fix", "jobs_map"]
IMG_SRC = re.compile(r"/api/v1/files/([0-9a-f-]{36})/content")


def all_jobs():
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


def download(token, file_id, out):
    req = urllib.request.Request(BASE + "/api/v1/files/%s/content" % file_id, headers={"Authorization": "Bearer " + token})
    data = urllib.request.urlopen(req, timeout=120).read()
    if os.path.exists(out):
        shutil.copy(out, out[:-4] + ".prev.png")
    os.makedirs(os.path.dirname(out), exist_ok=True)
    open(out, "wb").write(data)
    return len(data)


def image_ids(page):
    """File ids of every generated picture now shown in the chat."""
    srcs = page.eval_on_selector_all("img", "els => els.map(e => e.getAttribute('src') || '')")
    return [m.group(1) for s in srcs for m in [IMG_SRC.search(s)] if m]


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
    page.goto(BASE + "/?" + urllib.parse.urlencode(params), wait_until="domcontentloaded")
    page.locator("#chat-input").wait_for(state="visible", timeout=60000)   # the page keeps a live connection: never "idle"
    page.wait_for_timeout(2000)
    page.keyboard.press("Escape")   # closes a "what's new" dialog if one opens
    before = set(image_ids(page))
    if src:
        page.locator("input[type=file]").first.set_input_files(os.path.join(DEST, src))
        page.wait_for_timeout(8000)   # the upload
        before = set(image_ids(page))   # the uploaded source counts as already there
        box = page.locator("#chat-input")
        box.click()
        page.keyboard.insert_text("Edit the attached image. " + job["prompt"])
        page.keyboard.press("Enter")
    print("  %d sent, waiting (up to %d min)..." % (n, opts["wait"]), flush=True)
    page.wait_for_timeout(20000)
    page.screenshot(path=os.path.join(debug_dir, "prompt_%d_sent.png" % n), full_page=True)   # what the page looked like
    deadline = time.time() + opts["wait"] * 60
    while time.time() < deadline:
        page.wait_for_timeout(5000)
        new = [i for i in image_ids(page) if i not in before]
        if new:
            out = os.path.join(DEST, job["out"])
            size = download(token, new[-1], out)
            print("made %d %s (%d KB)" % (n, job["out"], size // 1024), flush=True)
            return True
    shot = os.path.join(debug_dir, "prompt_%d.png" % n)
    page.screenshot(path=shot, full_page=True)
    print("failed %d %s: no picture after %d min; page saved to %s" % (n, job["out"], opts["wait"], shot), flush=True)
    return False


def main():
    args = sys.argv[1:]
    opts = {"headless": "--headless" in args, "temporary": "--temporary" in args, "wait": 15, "model": "deepseek-v4.1-flash"}
    for flag in ("--wait", "--model"):
        if flag in args:
            i = args.index(flag)
            opts[flag[2:]] = int(args[i + 1]) if flag == "--wait" else args[i + 1]
            del args[i:i + 2]
    args = [a for a in args if not a.startswith("--") or a == "--list"]
    jobs = all_jobs()
    if not args or args == ["--list"]:
        for n, j in enumerate(jobs, 1):
            done = "done" if os.path.exists(os.path.join(DEST, j["out"])) else ""
            print("%2d  %-40s %-8s %s" % (n, j["out"], "edit" if j.get("src") else "", done))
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
