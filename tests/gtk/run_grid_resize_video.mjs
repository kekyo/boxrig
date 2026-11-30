/* boxrig - Under MIT. */
import assert from "node:assert/strict";
import { execFileSync, spawn } from "node:child_process";
import { once } from "node:events";
import { mkdirSync, readFileSync, writeFileSync } from "node:fs";
import { join, resolve } from "node:path";
import { setTimeout as delay } from "node:timers/promises";
import { fileURLToPath } from "node:url";

const [binary, renderer, output, allocate] = process.argv.slice(2);
if (binary === "--pty") {
  const report = () => writeFileSync(renderer, String(process.stdout.rows));
  process.stdout.on("resize", report);
  report();
  process.stdin.setRawMode(true);
  process.stdin.on("data", () => {
    const rows = process.stdout.rows;
    let text = "\x1b[?25l\x1b[2J\x1b[H";
    for (let row = 0; row <= rows; row++) {
      const color = row === 1 ? "220;48;66" : row === rows ? "32;207;116" : "89;89;89";
      text += (row ? "\r\n" : "") + "\x1b[48;2;" + color + "m      \x1b[0m";
    }
    process.stdout.write(text);
  });
  process.stdout.write("\x1b]2;boxrig-resize-video\x07");
} else {
  const directory = resolve(output, renderer);
  mkdirSync(directory, { recursive: true });
  const mark = join(directory, "rows");
  const movie = join(directory, "resize.mkv");
  const wm = spawn(allocate, ["--wm"], { stdio: ["pipe", "pipe", "inherit"] });
  await once(wm.stdout, "data");
  const app = spawn(binary, ["--renderer=" + renderer, "--", process.execPath,
    fileURLToPath(import.meta.url), "--pty", mark], {
    env: { ...process.env, GDK_BACKEND: "x11", GTK_THEME: "Adwaita", GDK_SCALE: "1",
      BOXRIG_GRID_ALIGNMENT: "auto", BOXRIG_SCROLLBAR: "never", LIBGL_ALWAYS_SOFTWARE: "1",
      GTK_USE_PORTAL: "0", GIO_USE_VFS: "local", NO_AT_BRIDGE: "1", GTK_A11Y: "none", GTK_IM_MODULE: "gtk-im-context-simple" },
    stdio: ["ignore", "ignore", "inherit"],
  });
  const input = (...args) => execFileSync("xdotool", args, { encoding: "utf8" }).trim();
  const wait = async (name, check) => {
    const deadline = Date.now() + 30000;
    do {
      assert.equal(app.exitCode, null, "terminal exited");
      const result = check();
      if (result) return result;
      await delay(25);
    } while (Date.now() < deadline);
    throw Error("Timed out waiting for " + name);
  };
  const stop = async (child, signal) => {
    if (child.exitCode !== null || child.signalCode !== null) return;
    const done = once(child, "close");
    child.kill(signal);
    await done;
  };
  try {
    const window = await wait("PTY title", () => {
      try { return input("search", "--onlyvisible", "--name", "^boxrig-resize-video$"); }
      catch { return false; }
    });
    execFileSync(allocate, [window, "640", "420", "--maximize"]);
    await wait("maximized GTK window", () => {
      const hints = execFileSync("xprop", ["-id", window, "WM_NORMAL_HINTS"], { encoding: "utf8" });
      return !hints.includes("resize increment") || hints.includes("resize increment: 1 by 1");
    });
    const geometry = Object.fromEntries(input("getwindowgeometry", "--shell", window)
      .split("\n").map(line => line.split("=")));
    const resize = h => execFileSync(allocate, [window, geometry.WIDTH, String(h)]);
    // A maximized GtkWindow uses a different decoration height. Find an
    // exact row boundary before painting the stationary PTY markers.
    let height = Number(geometry.HEIGHT);
    let rows = Number(readFileSync(mark, "utf8"));
    for (let i = 0; i < 64; i++) {
      resize(--height);
      await delay(55);
      const observed = Number(readFileSync(mark, "utf8"));
      if (observed === rows - 1) break;
      rows = observed;
    }
    assert.equal(Number(readFileSync(mark, "utf8")), rows - 1);
    resize(++height);
    await wait("exact PTY height", () => Number(readFileSync(mark, "utf8")) === rows);
    input("windowfocus", "--sync", window, "key", "r");
    const capture = ["-f", "x11grab", "-framerate", "120", "-draw_mouse", "0", "-video_size",
      "8x" + height, "-i", process.env.DISPLAY + "+" + (Number(geometry.X) + 26) + "," + geometry.Y];
    const raw = ["-threads", "1", "-pix_fmt", "rgb24", "-f", "rawvideo", "pipe:1"];
    const marker = (frame, red, green, blue) => {
      const positions = [];
      for (let y = 0; y < height; y++) {
        const i = (y * 8 + 4) * 3;
        if (frame[i] === red && frame[i + 1] === green && frame[i + 2] === blue) positions.push(y);
      }
      return positions;
    };
    const picture = () => execFileSync("ffmpeg", ["-v", "error", ...capture, "-frames:v", "1", ...raw]);
    const baseline = await wait("painted rows", () => {
      const image = picture();
      const bottom = marker(image, 32, 207, 116), top = marker(image, 220, 48, 66);
      return bottom.length && top.length && { bottom, top };
    });
    resize(height - 1);
    await wait("one fewer complete PTY row", () => Number(readFileSync(mark, "utf8")) === rows - 1);
    await wait("bottom row at shortened edge", () =>
      marker(picture(), 32, 207, 116).at(-1) === baseline.bottom.at(-1) - 1);
    const shortened = marker(picture(), 220, 48, 66);
    assert.equal(shortened.at(-1), baseline.top.at(-1) - 1, "preceding row remains visible");
    const recorder = spawn("ffmpeg", ["-y", "-v", "error", ...capture, "-threads", "1", "-c:v", "ffv1",
      "-g", "1", "-stats_period", "0.05", "-progress", "pipe:1", movie], { stdio: ["ignore", "pipe", "inherit"] });
    try {
      await once(recorder.stdout, "data");
      for (let i = 0; i < 24; i++) {
        resize(height - (i % 2));
        await delay(35);
      }
    } finally { await stop(recorder, "SIGINT"); }
    const recording = execFileSync("ffmpeg", ["-v", "error", "-i", movie, "-fps_mode", "passthrough", ...raw],
      { maxBuffer: 64 * 1024 * 1024 });
    const size = height * 8 * 3;
    assert(recording.length >= size * 24 && recording.length % size === 0);
    const ends = new Set();
    for (let offset = 0; offset < recording.length; offset += size) {
      const bottom = marker(recording.subarray(offset, offset + size), 32, 207, 116);
      assert(Math.abs(bottom[0] - baseline.bottom[0]) <= 1 &&
        Math.abs(bottom.at(-1) - baseline.bottom.at(-1)) <= 1,
        renderer + " moved or lost the bottom row in frame " + offset / size + " (" + bottom + ")");
      ends.add(bottom.at(-1));
    }
    assert.equal(ends.size, 2, "recording contains both allocations");
    console.log("PASS", renderer, recording.length / size, "resize frames");
  } finally { await stop(app, "SIGTERM"); await stop(wm, "SIGTERM"); }
}
