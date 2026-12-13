import fs from "node:fs";
import http from "node:http";
import path from "node:path";
import { fileURLToPath, pathToFileURL } from "node:url";

const REQUIRED_FILES = ["index.html", "index.js", "index.pck", "index.wasm", "index.audio.worklet.js", "index.audio.position.worklet.js"];
const MIME_TYPES = {
  ".html": "text/html; charset=utf-8",
  ".js": "text/javascript; charset=utf-8",
  ".mjs": "text/javascript; charset=utf-8",
  ".wasm": "application/wasm",
  ".pck": "application/octet-stream",
  ".png": "image/png",
  ".webp": "image/webp",
  ".svg": "image/svg+xml",
  ".json": "application/json; charset=utf-8"
};

export function validateBuild(buildDir) {
  return REQUIRED_FILES.filter((name) => {
    const file = path.join(buildDir, name);
    return !fs.existsSync(file) || fs.statSync(file).size === 0;
  });
}

export function resolveBuildFile(buildDir, urlPath) {
  let decoded;
  try {
    decoded = decodeURIComponent(String(urlPath).split("?", 1)[0]);
  } catch {
    return null;
  }
  if (decoded.split("/").includes("..")) return null;
  const relative = decoded.replace(/^\/+/, "") || "index.html";
  const root = path.resolve(buildDir);
  const resolved = path.resolve(root, relative);
  if (resolved !== root && !resolved.startsWith(`${root}${path.sep}`)) return null;
  return resolved;
}

export function isIgnorableBootstrapFailure(urlPath, error) {
  return error === "net::ERR_ABORTED" && ["/index.wasm", "/index.pck"].includes(urlPath);
}

function createServer(buildDir) {
  return http.createServer((request, response) => {
    const requestUrl = new URL(request.url ?? "/", "http://127.0.0.1");
    const file = resolveBuildFile(buildDir, requestUrl.pathname);
    if (!file || !fs.existsSync(file) || !fs.statSync(file).isFile()) {
      response.writeHead(404, { "Content-Type": "text/plain; charset=utf-8" });
      response.end("Not found");
      return;
    }
    response.writeHead(200, {
      "Content-Type": MIME_TYPES[path.extname(file).toLowerCase()] ?? "application/octet-stream",
      "Cache-Control": "no-store",
      "Cross-Origin-Opener-Policy": "same-origin",
      "Cross-Origin-Embedder-Policy": "require-corp",
      "Cross-Origin-Resource-Policy": "same-origin",
      "X-Content-Type-Options": "nosniff"
    });
    fs.createReadStream(file).pipe(response);
  });
}

function percentile(values, fraction) {
  if (values.length === 0) return 0;
  const sorted = [...values].sort((left, right) => left - right);
  return sorted[Math.min(sorted.length - 1, Math.ceil((sorted.length - 1) * fraction))];
}

function recordPage(page, origin, report) {
  page.on("console", (message) => {
    const entry = { type: message.type(), text: message.text().slice(0, 500) };
    report.console.push(entry);
  });
  page.on("pageerror", (error) => report.page_errors.push(String(error.message ?? error).slice(0, 500)));
  page.on("requestfailed", (request) => {
    if (request.url().startsWith(origin)) {
      const pathname = new URL(request.url()).pathname;
      const error = request.failure()?.errorText ?? "failed";
      const target = isIgnorableBootstrapFailure(pathname, error)
        ? report.ignored_request_failures
        : report.failed_requests;
      target.push({ url: pathname, error });
    }
  });
  page.on("response", (response) => {
    if (response.url().startsWith(origin) && response.status() >= 400) {
      report.failed_requests.push({ url: new URL(response.url()).pathname, error: `HTTP ${response.status()}` });
    }
  });
}

// Check the exported game with browser touch events, including a simulated
// cutout. Use CSS pixels for both the screenshot and the touch coordinates.
async function checkPhone(browser, origin, timeout, screenshotPath, report) {
  const page = await browser.newPage({
    viewport: { width: 390, height: 844 }, deviceScaleFactor: 3, isMobile: true, hasTouch: true
  });
  recordPage(page, origin, report);
  const cdp = await page.context().newCDPSession(page);
  const insets = { top: 50, bottom: 34, left: 6, right: 10 };
  await cdp.send("Emulation.setSafeAreaInsetsOverride", { insets });
  await page.goto(origin, { waitUntil: "domcontentloaded", timeout });
  await page.waitForFunction(() => globalThis.__cogameRuntimeReady?.version === 1 && !document.getElementById("loading"), null, { timeout });

  report.phone = { device_scale: 3, insets, frames: [] };
  for (const [width, height] of [[390, 844], [390, 650], [844, 390], [390, 844]]) {
    await page.setViewportSize({ width, height });
    const expected = { width: width - insets.left - insets.right, height: height - insets.top - insets.bottom };
    await page.waitForFunction(({ expected, insets }) => {
      const canvas = document.querySelector("canvas");
      const rect = canvas.getBoundingClientRect();
      return canvas.width === expected.width && canvas.height === expected.height &&
        rect.x === insets.left && rect.y === insets.top && rect.width === canvas.width && rect.height === canvas.height;
    }, { expected, insets }, { timeout: 5000 });
    // Let Godot apply the new canvas size, then lay out the menu.
    await page.evaluate(async () => {
      for (let frame = 0; frame < 3; frame++) await new Promise(resolve => requestAnimationFrame(resolve));
    });
    report.phone.frames.push(expected);
    if (width > height) await checkTitleTouch(page, screenshotPath, report, true);
  }

  await checkTitleTouch(page, screenshotPath, report, false);
}

async function checkTitleTouch(page, screenshotPath, report, landscape) {
  const { default: sharp } = await import("sharp");
  const rect = await page.locator("canvas").boundingBox();
  const capture = async (name) => {
    const file = path.parse(screenshotPath);
    const image = await page.screenshot({ path: path.join(file.dir, file.name + "-" + name + ".png"), scale: "css" });
    return sharp(image).extract({
      left: Math.round(rect.x + rect.width * 0.1), top: Math.round(rect.y + rect.height * 0.4),
      width: Math.floor(rect.width * 0.8), height: Math.floor(rect.height * 0.4)
    }).removeAlpha().resize(48, 48).raw().toBuffer();
  };
  const orientation = landscape ? "landscape" : "portrait";
  const metric = landscape ? "landscape_menu_change" : "menu_change";
  const before = await capture(orientation);
  // New Game moves from the leftmost button to the top of the stack.
  const x = rect.x + rect.width * (landscape ? 0.15 : 0.5);
  const y = rect.y + rect.height * (landscape ? 0.76 : 0.39) + 24;
  await page.touchscreen.tap(Math.round(x), Math.round(y));
  // A menu transition should change a broad region, even with animated scenery.
  for (let attempt = 0; attempt < 5; attempt++) {
    const after = await capture(orientation + "-mode");
    const changed = before.reduce((count, value, i) => count + (Math.abs(value - after[i]) > 15 ? 1 : 0), 0);
    report.phone[metric] = Number((changed / before.length).toFixed(3));
    if (report.phone[metric] >= 0.12) {
      if (landscape) await page.keyboard.press("Escape");
      return;
    }
  }
  throw new Error("The " + orientation + " title did not respond to touch");
}

async function runSmoke() {
  const root = path.resolve(path.dirname(fileURLToPath(import.meta.url)), "../..");
  const buildDir = path.resolve(process.env.COGAME_WEB_SMOKE_DIR ?? path.join(root, "build/web-smoke"));
  const reportPath = path.resolve(process.env.COGAME_WEB_SMOKE_REPORT ?? path.join(root, "outputs/web_runtime_report.json"));
  const screenshotPath = path.resolve(process.env.COGAME_WEB_SMOKE_SCREENSHOT ?? path.join(root, "outputs/web_runtime.png"));
  const timeoutMs = Number(process.env.COGAME_WEB_SMOKE_TIMEOUT_MS ?? 30000);
  const missing = validateBuild(buildDir);
  if (missing.length > 0) throw new Error(`Web build is missing required files: ${missing.join(", ")}`);

  fs.mkdirSync(path.dirname(reportPath), { recursive: true });
  fs.mkdirSync(path.dirname(screenshotPath), { recursive: true });
  const report = {
    version: 1,
    status: "failed",
    startup_ms: 0,
    canvas: {},
    animation_frames: {},
    console: [],
    page_errors: [],
    failed_requests: [],
    ignored_request_failures: []
  };
  const server = createServer(buildDir);
  await new Promise((resolve, reject) => {
    server.once("error", reject);
    server.listen(0, "127.0.0.1", resolve);
  });
  const address = server.address();
  const origin = `http://127.0.0.1:${address.port}`;
  let browser;
  try {
    const { chromium } = await import("playwright");
    const launchOptions = { headless: true };
    if (process.env.COGAME_CHROMIUM_PATH) launchOptions.executablePath = process.env.COGAME_CHROMIUM_PATH;
    browser = await chromium.launch(launchOptions);
    const page = await browser.newPage({ viewport: { width: 1280, height: 720 }, deviceScaleFactor: 1 });
    recordPage(page, origin, report);
    const started = performance.now();
    await page.goto(origin, { waitUntil: "domcontentloaded", timeout: timeoutMs });
    await page.waitForFunction(() => globalThis.__cogameRuntimeReady?.version === 1, null, { timeout: timeoutMs });
    report.startup_ms = Number((performance.now() - started).toFixed(3));
    report.canvas = await page.locator("canvas").first().evaluate((canvas) => {
      const rect = canvas.getBoundingClientRect();
      return { width: canvas.width, height: canvas.height, css_width: rect.width, css_height: rect.height, visible: rect.width > 0 && rect.height > 0 };
    });
    if (!report.canvas.visible || report.canvas.width <= 0 || report.canvas.height <= 0) {
      throw new Error("Godot canvas is missing or has zero dimensions");
    }
    const timestamps = await page.evaluate(() => new Promise((resolve) => {
      const samples = [];
      const step = (timestamp) => {
        samples.push(timestamp);
        if (samples.length >= 121) resolve(samples);
        else requestAnimationFrame(step);
      };
      requestAnimationFrame(step);
    }));
    const intervals = timestamps.slice(1).map((value, index) => value - timestamps[index]);
    report.animation_frames = {
      sample_count: intervals.length,
      interval_p50_ms: Number(percentile(intervals, 0.50).toFixed(3)),
      interval_p95_ms: Number(percentile(intervals, 0.95).toFixed(3)),
      interval_max_ms: Number(Math.max(...intervals).toFixed(3))
    };
    if (intervals.length !== 120 || intervals.some((value) => !Number.isFinite(value) || value <= 0)) {
      throw new Error("Browser animation frames did not progress continuously");
    }
    await page.screenshot({ path: screenshotPath, fullPage: true });
    await page.close();
    await checkPhone(browser, origin, timeoutMs, screenshotPath, report);
    const consoleErrors = report.console.filter((entry) => entry.type === "error");
    if (report.page_errors.length > 0 || report.failed_requests.length > 0 || consoleErrors.length > 0) {
      throw new Error(`Browser errors: console=${consoleErrors.length} page=${report.page_errors.length} requests=${report.failed_requests.length}`);
    }
    report.status = "ok";
  } catch (error) {
    report.error = String(error?.stack ?? error).slice(0, 2000);
    throw error;
  } finally {
    fs.writeFileSync(reportPath, `${JSON.stringify(report, null, 2)}\n`);
    if (browser) await browser.close();
    await new Promise((resolve) => server.close(resolve));
  }
  console.log(`WEB_RUNTIME_SMOKE_OK startup_ms=${report.startup_ms} frame_p95_ms=${report.animation_frames.interval_p95_ms}`);
}

if (process.argv[1] && pathToFileURL(path.resolve(process.argv[1])).href === import.meta.url) {
  runSmoke().catch((error) => {
    console.error(error);
    process.exitCode = 1;
  });
}
