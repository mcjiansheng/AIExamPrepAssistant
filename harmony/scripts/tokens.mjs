// 由 client/src/tokens/tokens.json 生成鸿蒙 resources：
//   entry/src/main/resources/base/element/color.json   浅色配色 + 课程色
//   entry/src/main/resources/dark/element/color.json   深色配色
//   entry/src/main/resources/base/element/float.json   字号、圆角、间距、布局尺寸
// 用法：node harmony/scripts/tokens.mjs（在仓库根目录运行）
import { readFileSync, writeFileSync } from 'node:fs';

const root = new URL('../../', import.meta.url);
const tokens = JSON.parse(readFileSync(new URL('client/src/tokens/tokens.json', root), 'utf8'));
const res = new URL('harmony/entry/src/main/resources/', root);

const toHex = (value) => {
  const m = /^rgba?\(([^)]+)\)$/.exec(value);
  if (!m) return value;
  const [r, g, b, a = '1'] = m[1].split(',').map((s) => s.trim());
  const alpha = Math.round(Number(a) * 255).toString(16).padStart(2, '0').toUpperCase();
  const hex = [r, g, b].map((n) => Number(n).toString(16).padStart(2, '0').toUpperCase()).join('');
  return `#${alpha}${hex}`;
};
const name = (key) => key.replaceAll('.', '_').replaceAll('-', '_');

const colors = (palette) => [
  { name: 'start_window_background', value: toHex(palette['bg.page']) },
  ...Object.entries(palette).map(([k, v]) => ({ name: name(k), value: toHex(v) })),
  ...tokens.course.map((v, i) => ({ name: `course_${i}`, value: v })),
];

writeFileSync(new URL('base/element/color.json', res), JSON.stringify({ color: colors(tokens.color.light) }, null, 2));
writeFileSync(new URL('dark/element/color.json', res), JSON.stringify({ color: colors(tokens.color.dark) }, null, 2));

const floats = [
  ...Object.entries(tokens.font.scale).flatMap(([k, [size, line]]) => [
    { name: `fs_${name(k)}`, value: `${size}fp` },
    { name: `lh_${name(k)}`, value: `${line}fp` },
  ]),
  ...Object.entries(tokens.radius).map(([k, v]) => ({ name: `radius_${k}`, value: `${v}vp` })),
  ...tokens.space.map((v, i) => ({ name: `space_${i}`, value: `${v}vp` })),
  { name: 'layout_rail', value: `${tokens.layout.rail}vp` },
  { name: 'layout_sidebar', value: `${tokens.layout.sidebar}vp` },
  { name: 'layout_reading_max', value: `${tokens.layout['reading-max']}vp` },
  { name: 'layout_content_max', value: `${tokens.layout['content-max']}vp` },
  { name: 'assistant_md', value: `${tokens.layout.assistant.md}vp` },
  { name: 'assistant_lg', value: `${tokens.layout.assistant.lg}vp` },
  { name: 'assistant_xl', value: `${tokens.layout.assistant.xl}vp` },
];
writeFileSync(new URL('base/element/float.json', res), JSON.stringify({ float: floats }, null, 2));
console.log(`harmony tokens: ${Object.keys(tokens.color.light).length} light / ${Object.keys(tokens.color.dark).length} dark colors, ${floats.length} floats`);
