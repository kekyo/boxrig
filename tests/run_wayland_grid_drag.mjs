/* boxrig - Under MIT. */
import assert from 'node:assert/strict';
import { execFileSync, spawn } from 'node:child_process';
import { once } from 'node:events';
import { existsSync, mkdirSync, mkdtempSync, openSync, closeSync, readFileSync, renameSync, rmSync, writeFileSync } from 'node:fs';
import { tmpdir } from 'node:os';
import { join, resolve } from 'node:path';
import { setTimeout as delay } from 'node:timers/promises';
import { fileURLToPath } from 'node:url';

const [frontend, sample, output] = process.argv.slice(2);
if (frontend === '--pty') {
  let cell, input = '', acknowledgements = 0;
  const report = () => {
    if (!cell) return;
    writeFileSync(sample + '.new', JSON.stringify({
      grid: process.stdout.getWindowSize(), cell, acknowledgements,
    }));
    renameSync(sample + '.new', sample);
  };
  process.stdout.on('resize', report);
  process.stdin.setRawMode(true);
  process.stdin.on('data', bytes => {
    input += bytes.toString();
    const size = /\x1b\[6;(\d+);(\d+)t/.exec(input);
    if (size) cell = [Number(size[2]), Number(size[1])];
    if (!cell) return;
    if (input.includes('z')) {
      acknowledgements++;
      process.stdout.write('\x1b]2;grid-ack-' + acknowledgements + '\x07z');
    }
    input = '';
    report();
  });
  process.stdout.write('\x1b]2;boxrig-grid-drag\x07\x1b[?25l\x1b[16t');
} else {
  const dir = resolve(output, frontend);
  mkdirSync(dir, { recursive: true });
  const runtime = mkdtempSync(join(tmpdir(), 'boxrig-grid-drag-'));
  const env = { ...process.env, XDG_RUNTIME_DIR: runtime, WAYLAND_DISPLAY: 'grid-drag',
    GDK_BACKEND: 'wayland', GTK_THEME: 'Adwaita', GDK_SCALE: '1', GSK_RENDERER: 'cairo',
    GTK_IM_MODULE: 'gtk-im-context-simple', GTK_A11Y: 'none', NO_AT_BRIDGE: '1',
    GIO_USE_VFS: 'local', GTK_USE_PORTAL: '0', LIBGL_ALWAYS_SOFTWARE: '1',
    BOXRIG_SCROLLBAR: 'never', BOXRIG_WAYLAND_DECORATION: 'none' };
  const config = join(runtime, 'weston.ini');
  writeFileSync(config, '[shell]\nbackground-image=\nbackground-color=0xff181818\npanel-position=none\nlocking=false\nanimation=none\n');
  const log = join(dir, 'weston.log');
  const outputWidth = 1402, outputHeight = 901;
  const weston = spawn('weston', ['--debug', '--backend=x11', '--renderer=pixman', '--width=' + outputWidth,
    '--height=' + outputHeight, '--socket=grid-drag', '--idle-time=0', '--config=' + config, '--log=' + log], { env, stdio: 'ignore' });
  const trace = join(dir, 'client.log');
  const mark = join(runtime, 'pty');
  const fd = openSync(trace, 'w');
  let app;
  const run = (name, args) => execFileSync(name, args, { env, encoding: 'utf8', timeout: 5000 });
  const stop = async (child) => {
    if (!child || child.exitCode !== null || child.signalCode !== null) return;
    const closed = once(child, 'close');
    child.kill();
    await closed;
  };
  const until = async (label, check) => {
    const end = Date.now() + 15000;
    do {
      assert.equal(weston.exitCode, null, 'Weston exited');
      if (app) assert.equal(app.exitCode, null, 'sample exited');
      const result = check();
      if (result) return result;
      await delay(20);
    } while (Date.now() < end);
    throw Error(label);
  };
  // Use the compositor's actual view, which includes any client-side shadows.
  const bounds = () => {
    const view = run('weston-debug', ['scene-graph']).split(/(?=View \d+ \(role )/)
      .find(v => v.includes('role xdg_toplevel') && v.includes('PID ' + app.pid + ','));
    const m = /position: \((-?\d+), (-?\d+)\) -> \((-?\d+), (-?\d+)\)/.exec(view ?? '');
    return m && { x: +m[1], y: +m[2], width: +m[3] - +m[1], height: +m[4] - +m[2] };
  };
  const protocol = () => readFileSync(trace, 'utf8');
  const geometries = log => log.match(/xdg_surface[@#]\d+\.set_window_geometry\([^)]+\)/g) ?? [];
  // xdg window geometry excludes decoration shadows in the compositor view.
  const hasSize = (offset, width, height) =>
    geometries(protocol().slice(offset)).at(-1)?.endsWith(', ' + width + ', ' + height + ')');
  const pty = () => JSON.parse(readFileSync(mark, 'utf8'));
  const grid = () => pty().grid;
  const acknowledge = async () => {
    const next = pty().acknowledgements + 1;
    const offset = protocol().length;
    run('xdotool', ['key', 'z']);
    await until('painted PTY acknowledgement', () => {
      const log = protocol().slice(offset);
      const title = log.indexOf('.set_title("grid-ack-' + next + '")');
      return title >= 0 && /wl_surface[@#]\d+\.attach\(wl_buffer/.test(log.slice(title));
    });
  };
  const move = (x, y) => run('xdotool', ['mousemove', String(Math.floor(x)), String(Math.floor(y))]);
  try {
    await until('Weston socket', () => existsSync(join(runtime, env.WAYLAND_DISPLAY)));
    const id = await until('Weston output', () => /window id (\d+)/.exec(readFileSync(log, 'utf8'))?.[1]);
    app = spawn(resolve(sample), ['--renderer=' + (frontend === 'wayland' ? 'wayland' : 'cairo'), '--',
      process.execPath, fileURLToPath(import.meta.url), '--pty', mark], {
      env: { ...env, WAYLAND_DEBUG: 'client' }, stdio: ['ignore', 'ignore', fd] });
    await until('painted terminal', () => existsSync(mark) && bounds());
    if (frontend === 'gtk3') {
      const maps = readFileSync('/proc/' + app.pid + '/maps', 'utf8');
      const matches = maps.matchAll(/(\/\S*\/lib(?:gtk|gdk)-3\.so\.\S+)/g);
      const libraries = [...new Set(Array.from(matches, match => match[1]))];
      assert.equal(libraries.length, 2, 'expected the GTK3 and GDK3 libraries');
      console.log('GTK3 runtime', ...libraries);
    }
    run('xdotool', ['windowfocus', '--sync', id]);
    const initial = bounds();
    move(initial.x + initial.width / 2, initial.y + initial.height / 2);
    run('xdotool', ['keydown', 'Super_L', 'mousedown', '1']);
    move(650, 400);
    run('xdotool', ['mouseup', '1', 'keyup', 'Super_L']);
    for (const [axis, component] of [['height', 1], ['width', 0]]) {
      for (const sign of [1, -1]) {
        const base = bounds(), before = grid();
        // GTK3 exposes resize handles on the real window edges. The other
        // clients can also be resized through Weston's compositor binding.
        const clientGrip = frontend === 'gtk3';
        const inset = clientGrip ? 3 : 12;
        const x = base.x + (component ? base.width / 2 : base.width - inset);
        const y = base.y + (component ? base.height - inset : base.height / 2);
        move(x, y);
        run('xdotool', clientGrip ? ['mousedown', '1'] : ['keydown', 'Super_L', 'mousedown', '3']);
        let held;
        let releaseOffset;
        try {
          for (const distance of [28, 65]) {
            const old = bounds()[axis], previousGrid = grid()[component];
            move(x + (component ? 0 : sign * distance), y + (component ? sign * distance : 0));
            await until('presented drag step on ' + axis, () =>
              bounds()[axis] !== old && grid()[component] !== previousGrid);
            if (frontend !== 'gtk4') {
              const steps = grid()[component] - before[component];
              assert.equal(bounds()[axis] - base[axis], steps * pty().cell[component],
                frontend + ' ' + axis + ' must advance in complete cells');
            }
          }
          held = { pixels: bounds()[axis], grid: grid() };
        } finally {
          releaseOffset = protocol().length;
          run('xdotool', clientGrip ? ['mouseup', '1'] : ['mouseup', '3', 'keyup', 'Super_L']);
          // Weston delegates the release dimensions back to the client. Wait
          // for its configure to be acknowledged before reading the final grid.
          await until('release acknowledgement', () =>
            /xdg_toplevel[@#]\d+\.configure\(0, 0,[\s\S]*xdg_surface[@#]\d+\.ack_configure/.test(protocol().slice(releaseOffset)));
        }
        // A PTY round trip lets the terminal process all pending allocation
        // events; a geometry query alone can observe the last held buffer.
        await acknowledge();
        assert.equal(bounds()[axis], held.pixels, frontend + ' ' + axis + ' changed on release');
        assert.deepEqual(grid(), held.grid, frontend + ' PTY grid changed on release');
        // A client could jump to the previous size and correct itself before
        // the PTY replies. Check intermediate submissions as well.
        const log = protocol();
        const lastGeometry = geometries(log.slice(0, releaseOffset)).at(-1);
        assert(lastGeometry, 'missing geometry while dragging');
        for (const submitted of geometries(log.slice(releaseOffset))) {
          assert.equal(submitted, lastGeometry, frontend + ' submitted an intermediate size on release');
        }
        assert(Math.sign(held.grid[component] - before[component]) === sign);
        console.log('PASS', frontend, axis, sign, held);
        if (component === 1 && sign === 1) {
          const normal = bounds();
          // Let Weston impose the desktop size, then return the choice of
          // geometry to the client. No application resize request is involved.
          for (const [key, mode] of [['m', 'maximize'], ['f', 'fullscreen']]) {
            const offset = protocol().length;
            run('xdotool', ['key', 'Super_L+Shift_L+' + key]);
            await until(mode + ' window and PTY', () => hasSize(offset, outputWidth, outputHeight) &&
              grid().every((size, i) => size > held.grid[i]));
            await acknowledge();
            run('xdotool', ['key', 'Super_L+Shift_L+' + key]);
            await until('restored window and PTY', () => bounds().width === normal.width &&
              bounds().height === normal.height && grid().every((size, i) => size === held.grid[i]));
            console.log('PASS', frontend, mode + ' and restore', normal.width, normal.height, grid());
          }
        }
      }
    }
    const offset = protocol().length;
    const before = grid();
    const tileWidth = Math.floor(outputWidth / 2);
    run('xdotool', ['key', 'Super_L+Shift_L+Left']);
    await until('half-screen tile and PTY', () => hasSize(offset, tileWidth, outputHeight) &&
      grid().every((size, i) => size > before[i]));
    await acknowledge();
    assert(hasSize(offset, tileWidth, outputHeight), 'tile must retain the size assigned by Weston');
    console.log('PASS', frontend, 'left tile', tileWidth, outputHeight, grid());
  } finally {
    await stop(app);
    await stop(weston);
    closeSync(fd);
    rmSync(runtime, { recursive: true, force: true });
  }
}
