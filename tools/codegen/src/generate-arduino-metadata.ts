import { mkdir, readFile, writeFile } from 'node:fs/promises';
import { basename, dirname, join } from 'node:path';
import { renderCodeTemplate } from './funcity-template.js';

const [output, version, ...groups] = process.argv.slice(2);
if (
  !output ||
  !version ||
  !/^[0-9]+\.[0-9]+\.[0-9]+[a-zA-Z0-9.+-]*$/u.test(version)
)
  throw new Error('Invalid package version');

// Each group has the same selection rule in the Arduino wrappers and IDF's CMake list.
const conditions = ['1', '!BOXRIG_VT', 'BOXRIG_VT', 'BOXRIG_KITTY_GRAPHICS'];
if (groups.length !== conditions.length)
  throw new Error('Missing embedded source group');
const files = groups.map((group) => group.trim().split(/\s+/u));
const [common, compact, vt, graphics] = files.map((group) =>
  group.map((file) => 'extras/' + file).join(' ')
);
const metadata = {
  version,
  common,
  compact,
  vt,
  graphics,
  description:
    'Compact serial log or Unicode VT terminal with optional Kitty graphics for LovyanGFX displays.',
};
await mkdir(output, { recursive: true });
for (const file of [
  'arduino/library.properties',
  'arduino/library.json',
  'espidf/CMakeLists.txt',
  'espidf/idf_component.yml',
]) {
  const source = 'packaging/' + file + '.in';
  await writeFile(
    join(output, basename(file)),
    await renderCodeTemplate(await readFile(source, 'utf8'), metadata, source)
  );
}
const path = 'packaging/arduino/source.c.in';
const template = await readFile(path, 'utf8');
for (const [index, group] of files.entries()) {
  for (const source of group) {
    const target = join(output, 'src', source);
    await mkdir(dirname(target), { recursive: true });
    await writeFile(
      target,
      await renderCodeTemplate(
        template,
        { source, condition: conditions[index] },
        path
      )
    );
  }
}
