import { mkdir, readFile, writeFile } from 'node:fs/promises';
import { join } from 'node:path';
import { renderCodeTemplate } from './funcity-template.js';

const [output, version] = process.argv.slice(2);
if (
  !output ||
  !version ||
  !/^[0-9]+\.[0-9]+\.[0-9]+[a-zA-Z0-9.+-]*$/u.test(version)
)
  throw new Error('Invalid package version');

await mkdir(output, { recursive: true });
for (const file of ['library.properties', 'library.json']) {
  const source = 'packaging/arduino/' + file + '.in';
  const template = await readFile(source, 'utf8');
  await writeFile(
    join(output, file),
    await renderCodeTemplate(template, { version }, source)
  );
}
