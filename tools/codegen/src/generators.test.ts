import { execFile } from 'node:child_process';
import {
  cp,
  mkdir,
  mkdtemp,
  readFile,
  rm,
  symlink,
  writeFile,
} from 'node:fs/promises';
import { tmpdir } from 'node:os';
import { resolve } from 'node:path';
import { fileURLToPath } from 'node:url';
import { promisify } from 'node:util';
import { afterEach, beforeEach, expect, test } from 'vitest';

const execute = promisify(execFile);
const repository = fileURLToPath(new URL('../../../', import.meta.url));
let root = '';

beforeEach(async () => {
  root = await mkdtemp(resolve(tmpdir(), 'boxrig-codegen-'));
  // Run the built tools in a fresh layout containing only their own package.
  // This also exercises runtime module resolution outside the source tree.
  await cp(
    resolve(repository, 'build/tools/codegen'),
    resolve(root, 'build/tools/codegen'),
    { recursive: true }
  );
  await mkdir(resolve(root, 'tools/codegen'), { recursive: true });
  await cp(
    resolve(repository, 'tools/codegen/package.json'),
    resolve(root, 'tools/codegen/package.json')
  );
  await symlink(
    resolve(repository, 'tools/codegen/node_modules'),
    resolve(root, 'tools/codegen/node_modules')
  );
});

afterEach(async () => {
  await rm(root, { recursive: true, force: true });
});

test('generators can execute from an external build directory', async () => {
  await cp(
    resolve(root, 'build/tools/codegen'),
    resolve(root, 'external/sdk/cache/tools'),
    {
      recursive: true,
    }
  );
  await writeFile(
    resolve(root, 'protocol.xml'),
    '<protocol><copyright>Copyright C</copyright></protocol>'
  );
  await execute(
    process.execPath,
    [
      'external/sdk/cache/tools/generate-wayland-notices.mjs',
      'notices.md',
      '1.48',
      'protocol.xml',
    ],
    { cwd: root }
  );
  expect(await readFile(resolve(root, 'notices.md'), 'utf8')).toContain(
    'Copyright C'
  );
});

test('notices retain every upstream copyright block and its source', async () => {
  const notices = [
    '\nCopyright A\nPermission & conditions.\n',
    '\nCopyright B\n',
  ];
  const paths = ['deps/wayland-protocols/stable/a.xml', 'resources/b.xml'];
  for (const [index, path] of paths.entries()) {
    await mkdir(resolve(root, path, '..'), { recursive: true });
    await writeFile(
      resolve(root, path),
      `<protocol><copyright>${notices[index]}</copyright></protocol>`
    );
  }
  await execute(
    process.execPath,
    [
      'build/tools/codegen/generate-wayland-notices.mjs',
      'notices.md',
      '1.47',
      ...paths,
    ],
    { cwd: root }
  );
  const output = await readFile(resolve(root, 'notices.md'), 'utf8');
  for (const notice of notices) expect(output).toContain(notice);
  expect(output).toContain('wayland-protocols/-/tree/1.47');
  expect(output).toContain('## stable/a.xml');
  expect(output).toContain('## resources/b.xml');
});

test('a protocol without a copyright block fails without publishing notices', async () => {
  await writeFile(resolve(root, 'protocol.xml'), '<protocol/>');
  await expect(
    execute(
      process.execPath,
      [
        'build/tools/codegen/generate-wayland-notices.mjs',
        'notices.md',
        '1.47',
        'protocol.xml',
      ],
      { cwd: root }
    )
  ).rejects.toThrow('Missing protocol copyright notice');
  await expect(readFile(resolve(root, 'notices.md'))).rejects.toMatchObject({
    code: 'ENOENT',
  });
});

test('one release version drives Arduino and PlatformIO dependency resolution', async () => {
  await cp(
    resolve(repository, 'packaging/arduino'),
    resolve(root, 'packaging/arduino'),
    { recursive: true }
  );
  const generator = 'build/tools/codegen/generate-arduino-metadata.mjs';
  const version = '1.2.3';
  await execute(process.execPath, [generator, 'boxrig', version], {
    cwd: root,
  });
  const arduino = await readFile(
    resolve(root, 'boxrig/library.properties'),
    'utf8'
  );
  const pio = JSON.parse(
    await readFile(resolve(root, 'boxrig/library.json'), 'utf8')
  );
  expect(arduino).toContain('name=boxrig\n');
  expect(arduino).toContain('version=' + version + '\n');
  expect(arduino).toContain('includes=boxrig.h');
  expect(arduino).toContain('depends=LovyanGFX');
  expect(pio.name).toBe('boxrig');
  expect(pio.version).toBe(version);
  expect(pio.dependencies['lovyan03/LovyanGFX']).toBeTruthy();
  await execute(process.execPath, [generator, 'vt', version, 'vt'], {
    cwd: root,
  });
  const properties = await readFile(
    resolve(root, 'vt/library.properties'),
    'utf8'
  );
  const manifest = JSON.parse(
    await readFile(resolve(root, 'vt/library.json'), 'utf8')
  );
  expect(properties).toContain('name=boxrig-vt\n');
  expect(properties).toContain('includes=boxrig_vt.h');
  expect(manifest.name).toBe('boxrig-vt');
  expect(manifest.version).toBe(version);
  expect(manifest.headers).toEqual(['boxrig_vt.h']);
  expect(manifest.dependencies).toEqual(pio.dependencies);
  await execute(
    process.execPath,
    [generator, 'graphics', version, 'graphics'],
    {
      cwd: root,
    }
  );
  const graphics = JSON.parse(
    await readFile(resolve(root, 'graphics/library.json'), 'utf8')
  );
  const includes = await readFile(
    resolve(root, 'graphics/library.properties'),
    'utf8'
  );
  expect(includes).toContain('includes=boxrig_graphics.h');
  expect(graphics.name).toBe('boxrig-graphics');
  expect(graphics.version).toBe(version);
  expect(graphics.headers).toEqual(['boxrig_graphics.h']);
  expect(graphics.dependencies).toEqual(pio.dependencies);
  await expect(
    execute(process.execPath, [generator, 'bad', '1.0.0\nname=oops'], {
      cwd: root,
    })
  ).rejects.toThrow('Invalid package version');
});
