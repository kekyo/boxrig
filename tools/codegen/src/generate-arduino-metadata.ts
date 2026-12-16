import { mkdir, readFile, writeFile } from 'node:fs/promises';
import { dirname, join } from 'node:path';
import { renderCodeTemplate } from './funcity-template.js';

const [output, version, profile = 'compact', ...groups] = process.argv.slice(2);
if (
  !output ||
  !['compact', 'vt', 'graphics', 'unified'].includes(profile) ||
  !version ||
  !/^[0-9]+\.[0-9]+\.[0-9]+[a-zA-Z0-9.+-]*$/u.test(version)
)
  throw new Error('Invalid package version');

const vt = profile === 'vt' || profile === 'graphics';
const metadata = {
  version,
  name: vt ? 'boxrig-' + profile : 'boxrig',
  header: vt ? 'boxrig_' + profile + '.h' : 'boxrig.h',
  description:
    profile === 'graphics'
      ? 'Unicode VT terminal with Kitty graphics for Arduino and LovyanGFX displays.'
      : vt
        ? 'Unicode VT terminal for Arduino and LovyanGFX displays.'
        : 'Compact 16-color ANSI log terminal for Arduino and LovyanGFX displays.',
  details: vt
    ? 'Use the VT core with UTF-8, true color, alternate screen, terminal replies and a small built-in font. The sketch configures the display.'
    : 'Write UTF-8 logs through Arduino Print and draw a 16-color ASCII grid with incremental RGB565 updates and optional DMA. The sketch configures the display.',
};
await mkdir(output, { recursive: true });
for (const file of ['library.properties', 'library.json']) {
  const source = 'packaging/arduino/' + file + '.in';
  const template = await readFile(source, 'utf8');
  await writeFile(
    join(output, file),
    await renderCodeTemplate(template, metadata, source)
  );
}

if (profile === 'unified') {
  const path = 'packaging/arduino/source.c.in';
  const template = await readFile(path, 'utf8');
  // Use the same groups as the build recipe so each file is compiled once.
  const conditions = ['1', '!BOXRIG_VT', 'BOXRIG_VT', 'BOXRIG_KITTY_GRAPHICS'];
  const [common, compact, vtSources, graphics] = groups.map((group) =>
    group
      .split(' ')
      .map((file) => 'extras/' + file)
      .join(' ')
  );
  for (const file of ['CMakeLists.txt', 'idf_component.yml']) {
    const source = 'packaging/espidf/' + file + '.in';
    await writeFile(
      join(output, file),
      await renderCodeTemplate(
        await readFile(source, 'utf8'),
        { ...metadata, common, compact, vt: vtSources, graphics },
        source
      )
    );
  }
  for (const [index, group] of groups.entries()) {
    for (const source of group.split(' ')) {
      const target = join(output, 'src', source);
      await mkdir(dirname(target), { recursive: true });
      await writeFile(
        target,
        await renderCodeTemplate(
          template,
          {
            source,
            condition: conditions[index],
          },
          path
        )
      );
    }
  }
}
