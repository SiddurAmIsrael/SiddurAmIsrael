// Builds the static site into site/dist: `node site/build.mjs`.
// No dependencies, no scripts in the pages, nothing loaded from elsewhere.
import { cpSync, mkdirSync, readdirSync, rmSync, writeFileSync } from 'node:fs';
import { dirname, join } from 'node:path';
import { fileURLToPath } from 'node:url';
import { languages } from './content.mjs';

export const ORIGIN = 'https://sidduramisrael.com';
export const MAIL = 'admin@sidduramisrael.com';
const STORE = 'https://apps.apple.com/app/id6776970833';
const PAGES = { home: '', support: 'support/', privacy: 'privacy/' };

// [title colour, second colour] of the app's sets, see color_theme.dart.
const SETS = [
  ['#102a63', '#9db0d8'], ['#000000', '#7a7a7a'], ['#0b5a33', '#0b7a43'], ['#151515', '#ffd21a'], ['#0a3c99', '#ffdc1a'],
  ['#b3131b', '#d0222b'], ['#1c1713', '#ff8a1f'], ['#46502a', '#8a8f55'], ['#6e4b12', '#d9a93a'],
  ['#5a1f6e', '#2f8fd8'], ['#08606e', '#1fa5b5'], ['#8a3f1d', '#d98b4b'], ['#6b1230', '#7c8f3a'],
];

// French puts a space before ? ! : ; and inside « »; the line must not break there.
const esc = (s) => s.replace(/ (?=[?!:;»])|(?<=«) /g, '\u00a0').replace(/[&<>"]/g, (c) => ({ '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;' })[c]);
export const path = (code, page) => `/${code === 'he' ? '' : `${code}/`}${PAGES[page]}`;

const phone = (t, name, alt, eager) =>
  `<div class="phone"><img src="/img/${t.code}-${name}.webp" width="640" height="1274" alt="${esc(alt)}"${eager ? '' : ' loading="lazy"'}></div>`;

const home = (t) => `
<section class="band hero">
  <svg class="arc" viewBox="0 0 1600 800" preserveAspectRatio="xMidYMid slice" aria-hidden="true"><path d="M-140 1010A1080 1000 0 0 1 1740 1010" fill="none" stroke="#fff" stroke-opacity=".1" stroke-width="5"/></svg>
  <div>
    <h1>${esc(t.title)}</h1>
    <p>${esc(t.lead)}</p>
    <a class="get" href="${STORE}">${esc(t.store)}</a>
    <small>${esc(t.device)}</small>
  </div>
  ${phone(t, 'day', t.home, true)}
</section>
<section class="band">
  <h2>${esc(t.nusachTitle)}</h2>
  <ul class="nus">${t.nusachim.map((n) => `<li>${esc(n)}</li>`).join('')}</ul>
  <p>${esc(t.nusachText)}</p>
</section>
<section class="band tint">
${t.features.map(([img, h, p]) => `<div class="row">${phone(t, img, h)}<div><h3>${esc(h)}</h3><p>${esc(p)}</p></div></div>`).join('\n')}
</section>
<section class="band ipad">
  <div><h2>${esc(t.ipadTitle)}</h2><p>${esc(t.ipadText)}</p></div>
  <div class="tablet"><img src="/img/${t.code}-ipad.webp" width="1200" height="1600" alt="${esc(t.ipadTitle)}" loading="lazy"></div>
</section>
<section class="colors">
  <div class="sets" aria-hidden="true">${SETS.map(([a, b]) => `<i style="background:${a};--t:${b}"></i>`).join('')}</div>
  <div class="band"><h2>${esc(t.colorsTitle)}</h2><p>${esc(t.colorsText)}</p>
  <h2 style="margin-top:clamp(48px,6vw,80px)">${esc(t.moreTitle)}</h2>
  <ul class="more">${t.more.map((m) => `<li>${esc(m)}</li>`).join('')}</ul>
  <a class="get dark" href="${STORE}">${esc(t.store)}</a></div>
</section>
<section class="band trust"><h2>${esc(t.trustTitle)}</h2><p>${esc(t.trustText)}</p><a href="${path(t.code, 'privacy')}">${esc(t.trustLink)}</a></section>`;

const support = (t) => `
<section class="band"><div class="text">
  <h1>${esc(t.supportTitle)}</h1><p class="lead">${esc(t.supportText)}</p>
  <a class="mail" dir="ltr" href="mailto:${MAIL}">${MAIL}</a>
  <h2>${esc(t.faqTitle)}</h2>
  <div class="faq">${t.faq.map(([q, a]) => `<details><summary>${esc(q)}</summary><p>${esc(a)}</p></details>`).join('')}</div>
</div></section>`;

const privacy = (t) => `
<section class="band"><div class="text">
  <h1>${esc(t.privacyTitle)}</h1><p class="lead">${esc(t.privacyLead)}</p><p class="date">${esc(t.updated)}</p>
  ${t.policy.map(([h, p]) => `<h2>${esc(h)}</h2><p>${esc(p)}</p>`).join('\n  ')}
  <a class="mail" dir="ltr" href="mailto:${MAIL}">${MAIL}</a>
</div></section>`;

const missing = (t) => `<section class="band"><div class="text"><h1>${esc(t.notFound)}</h1><p><a href="/">${esc(t.toHome)}</a></p></div></section>`;

function layout(t, page, body) {
  const all = Object.values(languages);
  const known = page in PAGES;
  const heading = { home: t.title, support: t.support, privacy: t.privacyTitle }[page] ?? t.notFound;
  const title = page === 'home' ? `${t.name}: ${t.title}` : `${heading} · ${t.name}`;
  const about = { home: t.lead, support: t.supportText, privacy: t.privacyLead }[page] ?? t.notFound;
  const link = (p) => `<a href="${path(t.code, p)}"${p === page ? ' aria-current="page"' : ''}>${esc(t[p])}</a>`;
  const langs = all.map((l) => `<a lang="${l.code}" hreflang="${l.code}" href="${path(l.code, known ? page : 'home')}"${l === t ? ' aria-current="true"' : ''}>${l.native}</a>`).join('');
  return `<!doctype html>
<html lang="${t.code}" dir="${t.dir}">
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width,initial-scale=1">
<title>${esc(title)}</title>
<meta name="description" content="${esc(about)}">
${known ? `<link rel="canonical" href="${ORIGIN}${path(t.code, page)}">
${all.map((l) => `<link rel="alternate" hreflang="${l.code}" href="${ORIGIN}${path(l.code, page)}">`).join('\n')}
<link rel="alternate" hreflang="x-default" href="${ORIGIN}${path('en', page)}">
<meta property="og:title" content="${esc(title)}">
<meta property="og:description" content="${esc(about)}">
<meta property="og:image" content="${ORIGIN}/img/${t.code}-share.jpg">
<meta name="twitter:card" content="summary_large_image">
<meta name="apple-itunes-app" content="app-id=6776970833">` : '<meta name="robots" content="noindex">'}
<meta name="theme-color" content="#1d418f">
<link rel="icon" href="/favicon.png"><link rel="apple-touch-icon" href="/img/icon.png">
<link rel="stylesheet" href="/style.css">
</head>
<body>
<a class="skip" href="#main">${esc(heading)}</a>
<nav class="top" aria-label="${esc(t.menu)}"><a class="brand" href="${path(t.code, 'home')}"><img src="/img/icon.png" width="36" height="36" alt="">${esc(t.name)}</a>${link('support')}${link('privacy')}</nav>
<nav class="langs" aria-label="${esc(t.languages)}">${langs}</nav>
<main id="main">${body}
</main>
<footer><nav aria-label="${esc(t.menu)}">${link('home')}${link('support')}${link('privacy')}</nav><a href="mailto:${MAIL}" dir="ltr">${MAIL}</a></footer>
</body>
</html>
`;
}

/** Every file of the site that is not a copy: path in the site -> text. */
export function render() {
  const files = {};
  for (const t of Object.values(languages)) {
    for (const [page, make] of Object.entries({ home, support, privacy })) {
      files[`${path(t.code, page)}index.html`] = layout(t, page, make(t));
    }
  }
  files['/404.html'] = layout(languages.he, 'missing', missing(languages.he));
  files['/robots.txt'] = `User-agent: *\nAllow: /\nSitemap: ${ORIGIN}/sitemap.xml\n`;
  files['/sitemap.xml'] = `<?xml version="1.0" encoding="UTF-8"?>\n<urlset xmlns="http://www.sitemaps.org/schemas/sitemap/0.9">\n${Object.keys(languages)
    .flatMap((l) => Object.keys(PAGES).map((p) => `<url><loc>${ORIGIN}${path(l, p)}</loc></url>`)).join('\n')}\n</urlset>\n`;
  files['/_headers'] = `/*
  Content-Security-Policy: default-src 'none'; img-src 'self'; style-src 'self' 'unsafe-inline'; font-src 'self'; base-uri 'none'; form-action 'none'; frame-ancestors 'none'
  X-Content-Type-Options: nosniff
  Referrer-Policy: no-referrer
  Permissions-Policy: geolocation=(), camera=(), microphone=()
/fonts/*
  Cache-Control: public, max-age=31536000, immutable
`;
  return files;
}

if (process.argv[1] === fileURLToPath(import.meta.url)) {
  const root = dirname(fileURLToPath(import.meta.url));
  const dist = join(root, 'dist');
  // Empty it rather than delete it: a preview server may hold the folder.
  mkdirSync(dist, { recursive: true });
  for (const old of readdirSync(dist)) rmSync(join(dist, old), { recursive: true, force: true });
  cpSync(join(root, 'public'), dist, { recursive: true });
  const files = render();
  for (const [name, text] of Object.entries(files)) {
    mkdirSync(dirname(join(dist, name)), { recursive: true });
    writeFileSync(join(dist, name), text);
  }
  console.log(`${Object.keys(files).length} files in ${dist}`);
}
