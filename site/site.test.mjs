import assert from 'node:assert/strict';
import { existsSync } from 'node:fs';
import { dirname, join } from 'node:path';
import test from 'node:test';
import { fileURLToPath } from 'node:url';
import { render } from './build.mjs';
import { languages } from './content.mjs';

const root = dirname(fileURLToPath(import.meta.url));
const files = render();
const pages = Object.entries(files).filter(([name]) => name.endsWith('.html'));

const shape = (v) => (Array.isArray(v) ? v.map(shape) : typeof v === 'object' ? Object.fromEntries(Object.entries(v).map(([k, x]) => [k, shape(x)])) : typeof v);

test('every language has all the texts', () => {
  for (const t of Object.values(languages)) {
    assert.deepEqual(shape(t), shape(languages.he), t.code);
    assert.ok(!JSON.stringify(t).includes('""'), `empty text in ${t.code}`);
  }
});

test('every link and file inside the site exists', () => {
  for (const [name, html] of pages) {
    for (const [, url] of html.matchAll(/(?:href|src)="(\/[^"]*)"/g)) {
      const found = url.endsWith('/') ? `${url}index.html` in files : existsSync(join(root, 'public', url));
      assert.ok(found, `${name}: ${url}`);
    }
  }
});

test('nothing is loaded from elsewhere, and there are no scripts', () => {
  for (const [name, html] of pages) {
    assert.doesNotMatch(html, /<script|src="http|<link rel="stylesheet" href="http/, name);
  }
});
