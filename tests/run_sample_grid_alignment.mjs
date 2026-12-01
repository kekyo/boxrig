/* boxrig - Under MIT. */
import assert from "node:assert/strict";
import { spawn, spawnSync } from "node:child_process";
import { once } from "node:events";
import {
  appendFileSync,
  existsSync,
  mkdtempSync,
  readFileSync,
  renameSync,
  rmSync,
  writeFileSync,
} from "node:fs";
import { tmpdir } from "node:os";
import { join, resolve } from "node:path";
import { setTimeout as delay } from "node:timers/promises";
import { fileURLToPath } from "node:url";

const [frontend, binary, renderer, allocator] = process.argv.slice(2);
if (frontend === "--pty") {
  const paint = (scroll = false) => {
    const [columns, rows] = process.stdout.getWindowSize();
    process.stdout.write(
      "\x1b[?25l\x1b[0m" +
        "\x1b[2J" + (scroll ? "\x1b[H\x1b[48;2;48;101;221m\x1b[2K\x1b[0m\x1b[S" : "") +
        "\x1b[H\x1b[48;2;226;34;83m\x1b[2K" +
        "\x1b[" +
        rows +
        ";1H\x1b[48;2;22;206;101m\x1b[2K\x1b[0m\x1b]2;boxrig-grid-bands\x07",
    );
    writeFileSync(binary + ".tmp", JSON.stringify({ columns, rows }));
    renameSync(binary + ".tmp", binary);
  };
  let overflowing = false;
  const repaint = () => paint(overflowing);
  process.stdout.on("resize", repaint);
  process.stdin.setRawMode(true);
  let blue = false;
  process.stdin.on("data", (bytes) => {
    appendFileSync(binary + ".input", bytes);
    if (bytes.includes("s")) { overflowing = true; repaint(); }
    if (bytes.includes("t")) { overflowing = false; repaint(); }
    if (bytes.includes("r")) {
      // Keep the same output while the host grows and shrinks by one row.
      process.stdout.removeListener("resize", repaint);
      const rows = process.stdout.rows;
      let output = "\x1b[3J\x1b[2J\x1b[H";
      for (let row = 0; row <= rows; row++) {
        if (row) output += "\r\n";
        const color = row === 0 ? "48;101;221" : row === 1 ? "226;34;83" : row === rows ? "22;206;101" : "16;16;16";
        output += "\x1b[48;2;" + color + "m   \x1b[0m";
      }
      process.stdout.write(output);
    }
    if (!bytes.includes("u")) return;
    blue = !blue;
    const color = blue ? "48;101;221" : "22;206;101";
    process.stdout.write(
      "\x1b[" +
        process.stdout.rows +
        ";1H\x1b[48;2;" +
        color +
        "m\x1b[2K\x1b[0m",
    );
  });
  process.stdout.write("\x1b[?1000h\x1b[?1006h\x1b[?1016h");
  paint();
} else {
  const width = 653,
    height = 419;
  // GTK3's kiosk window keeps its left, right and bottom resize handles.
  const border = frontend === "gtk3" ? 6 : 0;
  const contentWidth = width - 2 * border;
  const contentHeight = height - border;
  const firstRowColor = Buffer.from([226, 34, 83]);
  const lastRowColor = Buffer.from([22, 206, 101]);
  // GTK3 shades the top of the first row when scrollback is available.
  const isFirstRow = (pixel, y) => pixel.equals(firstRowColor) ||
    (frontend === "gtk3" && y < 2 && pixel[0] > 110 &&
      pixel[0] > 2 * pixel[2] && pixel[2] > 2 * pixel[1]);
  const pixelAt = (frame, x, y) => {
    const offset = 3 * (width * y + x);
    return frame.subarray(offset, offset + 3);
  };
  const directory = mkdtempSync(join(tmpdir(), "boxrig-grid-placement-"));
  const env = {
    ...process.env,
    LIBGL_ALWAYS_SOFTWARE: "1",
    GTK_A11Y: "none",
    GTK_IM_MODULE: "gtk-im-context-simple",
    GSK_RENDERER: "cairo",
    GIO_USE_VFS: "local",
    GTK_USE_PORTAL: "0",
    DBUS_SESSION_BUS_ADDRESS: "unix:path=/dev/null",
    BOXRIG_SCROLLBAR: "never",
    BOXRIG_WAYLAND_DECORATION: "none",
  };
  const onWayland = frontend !== "x11";
  const stop = async (child) => {
    if (!child || child.exitCode !== null || child.signalCode !== null) return;
    const closed = once(child, "close");
    child.kill("SIGTERM");
    await closed;
  };
  const until = async (description, check) => {
    const deadline = Date.now() + 30000;
    do {
      const result = check();
      if (result) return result;
      await delay(40);
    } while (Date.now() < deadline);
    throw Error(description);
  };
  let weston;
  try {
    let output;
    if (onWayland) {
      env.XDG_RUNTIME_DIR = directory;
      env.WAYLAND_DISPLAY = "grid-test";
      env.GDK_BACKEND = "wayland";
      const log = join(directory, "weston.log");
      weston = spawn(
        "weston",
        [
          "--backend=x11",
          "--shell=kiosk-shell.so",
          "--renderer=gl",
          "--socket=grid-test",
          "--no-config",
          "--idle-time=0",
          "--width=" + width,
          "--height=" + height,
          "--log=" + log,
        ],
        { env, stdio: "ignore" },
      );
      output = await until("Weston kiosk output was not mapped", () => {
        assert.equal(weston.exitCode, null);
        return (
          existsSync(join(directory, env.WAYLAND_DISPLAY)) &&
          existsSync(log) &&
          /window id (\d+)/.exec(readFileSync(log, "utf8"))?.[1]
        );
      });
    }
    for (const alignment of ["top", "auto"]) {
      const mark = join(directory, alignment);
      const app = spawn(
        resolve(binary),
        [
          "--renderer=" + renderer,
          "--",
          process.execPath,
          fileURLToPath(import.meta.url),
          "--pty",
          mark,
        ],
        {
          env: { ...env, BOXRIG_GRID_ALIGNMENT: alignment === "auto" ? undefined : alignment },
          stdio: ["ignore", "ignore", "inherit"],
        },
      );
      try {
        let window = output;
        if (!onWayland) {
          window = await until("X11 terminal was not mapped", () => {
            assert.equal(app.exitCode, null);
            return spawnSync(
              "xdotool",
              ["search", "--onlyvisible", "--name", "^boxrig-grid-bands$"],
              { env, encoding: "utf8" },
            ).stdout.trim();
          });
          assert.equal(
            spawnSync(
              allocator,
              [window, String(width), String(height)],
              { env },
            ).status,
            0,
          );
        }
        const capture = (frameHeight = height) => {
          const frame = spawnSync(
            "ffmpeg",
            [
              "-v",
              "error",
              "-f",
              "x11grab",
              "-framerate",
              "60",
              "-draw_mouse",
              "0",
              "-window_id",
              window,
              "-video_size",
              width + "x" + frameHeight,
              "-i",
              env.DISPLAY,
              "-frames:v",
              "1",
              "-threads",
              "1",
              "-pix_fmt",
              "rgb24",
              "-f",
              "rawvideo",
              "pipe:1",
            ],
            { env, maxBuffer: width * frameHeight * 4 },
          );
          assert.equal(frame.status, 0, frame.stderr.toString());
          return frame.stdout;
        };
        const readBands = () => {
          assert.equal(app.exitCode, null);
          if (!existsSync(mark)) return;
          const { columns, rows } = JSON.parse(readFileSync(mark, "utf8"));
          const pixels = capture();
          const red = [],
            green = [];
          for (let y = 0; y < height; y++) {
            // The nested compositor may paint its pointer at the test click (x = 100).
            const pixel = pixelAt(pixels, 200, y);
            if (isFirstRow(pixel, y)) red.push(y);
            if (pixel.equals(lastRowColor)) green.push(y);
          }
          if (
            red.length &&
            red.length === green.length &&
            rows === Math.floor(contentHeight / red.length) &&
            green.at(-1) - red[0] + 1 === rows * red.length
          ) {
            const gridWidth = columns * Math.floor(contentWidth / columns);
            assert(
              gridWidth > 0 && gridWidth < contentWidth,
              "fixture must leave a partial column",
            );
            for (const x of [0, gridWidth - 1, gridWidth, contentWidth - 1]) {
              assert.equal(
                isFirstRow(pixelAt(pixels, border + x, red[0]), red[0]),
                x < gridWidth,
                "the complete columns start at the left edge and the remaining pixels stay on the right",
              );
            }
            return { first: red[0], last: green.at(-1), cell: red.length };
          }
        };
        const bands = await until(
          "terminal did not paint the resized PTY",
          readBands,
        );
        const spare = contentHeight % bands.cell;
        assert(spare > 0);
        assert.equal(
          bands.first,
          0,
          frontend + " " + renderer + " " + alignment + " first row",
        );
        assert.equal(
          bands.last,
          contentHeight - 1 - spare,
          frontend + " " + renderer + " " + alignment + " last row",
        );
        if (frontend === "x11") {
          const hints = spawnSync("xprop", ["-id", window, "WM_NORMAL_HINTS"], {
            env,
            encoding: "utf8",
          });
          assert.equal(hints.status, 0);
          assert.match(
            hints.stdout,
            /resize increment: (?!1 by 1\b)/,
            "normal windows advertise cell-sized drag increments",
          );
        }
        if (alignment === "auto") {
          for (const [key, expectedTop] of [["s", spare], ["t", 0], ["s", spare]]) {
            assert.equal(spawnSync("xdotool", ["windowfocus", "--sync", window, "key", key], { env }).status, 0);
            const moved = await until("grid did not move after " + key, () => {
              const measured = readBands();
              return measured?.first === expectedTop && measured;
            });
            assert.equal(moved.last, contentHeight - 1 - spare + expectedTop);
          }
          const beforeClicks = readFileSync(mark + ".input", "utf8").length;
          const pointer = spawnSync(
            "xdotool",
            [
              "windowfocus",
              "--sync",
              window,
              "mousemove",
              "--window",
              window,
              String(border + 100),
              "2",
              "click",
              "1",
              "mousemove",
              "--window",
              window,
              String(border + 100),
              String(spare + 2),
              "click",
              "1",
              "key",
              "q",
            ],
            { env },
          );
          assert.equal(pointer.status, 0);
          const input = await until(
            "PTY did not receive the key following both clicks",
            () => {
              const received =
                existsSync(mark + ".input") &&
                readFileSync(mark + ".input", "utf8");
              return received && received.includes("q") && received;
            },
          );
          assert.equal(
            input.slice(beforeClicks),
            "\x1b[<0;101;3M\x1b[<0;101;3mq",
            frontend +
              " " +
              renderer +
              " pixel tracking at the first cell and in the margin",
          );
          // Exercise partial damage after each of the reusable frame buffers has been presented.
          for (let update = 0; update < 4; update++) {
            const color = update % 2 === 0 ? [48, 101, 221] : [22, 206, 101];
            assert.equal(spawnSync("xdotool", ["key", "u"], { env }).status, 0);
            const painted = await until("last row was not repainted", () => {
              const frame = capture();
              return (
                pixelAt(frame, 100, contentHeight - bands.cell).equals(
                  Buffer.from(color),
                ) && frame
              );
            });
            assert.deepEqual(
              [...pixelAt(painted, 100, contentHeight - 1)],
              color,
              "bottom pixel of the changed row",
            );
          }
          if (onWayland) {
            // The kiosk keeps its size while the shortcut changes the cell dimensions.
            for (const key of ["ctrl+plus", "ctrl+0"]) {
              assert.equal(
                spawnSync("xdotool", ["key", key], { env }).status,
                0,
              );
              const zoomed = await until(
                "terminal did not repaint after " + key,
                () => {
                  const measured = readBands();
                  if (!measured) return;
                  const ready =
                    key === "ctrl+0"
                      ? measured.cell === bands.cell
                      : measured.cell > bands.cell;
                  if (ready) return measured;
                },
              );
              assert.equal(zoomed.first, contentHeight % zoomed.cell);
              assert.equal(zoomed.last, contentHeight - 1);
            }
          }
          if (frontend === "x11") {
            assert.equal(spawnSync("xdotool", ["key", "r"], { env }).status, 0);
            let currentHeight = height;
            for (const frameHeight of [height, height + bands.cell, height]) {
              if (currentHeight !== frameHeight) {
                assert.equal(spawnSync(allocator, [window,
                  String(width), String(frameHeight)], { env }).status, 0);
                currentHeight = frameHeight;
              }
              const top = frameHeight === height ? spare : 0;
              const bottom = frameHeight - 1 - (top === 0 ? spare : 0);
              await until("unchanged output did not realign at height " + frameHeight, () => {
                const frame = capture(frameHeight);
                return pixelAt(frame, 3, top).equals(top ? firstRowColor : Buffer.from([48, 101, 221])) &&
                  pixelAt(frame, 3, bottom).equals(lastRowColor) &&
                  (top === 0 || pixelAt(frame, 3, top - 1).equals(Buffer.from([48, 101, 221]))) &&
                  (bottom === frameHeight - 1 || !pixelAt(frame, 3, bottom + 1).equals(lastRowColor));
              });
            }
          }
        }
        console.log("PASS", frontend, renderer, alignment, bands);
      } finally {
        await stop(app);
      }
    }
  } finally {
    await stop(weston);
    rmSync(directory, { recursive: true, force: true });
  }
}
