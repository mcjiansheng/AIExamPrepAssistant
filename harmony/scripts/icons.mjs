// 从 Iconify（material-symbols 集合）下载语义图标，写进 entry/src/main/resources/base/media/ic_<语义名>.svg。
// 为什么不用 Web 端的 lucide：lucide 是 stroke 描边图标，ArkUI Image 的 fillColor 不作用于 stroke，
// 无法按主题着色；material-symbols 是单色 fill 路径，fillColor 可以替换填充色（见 07 第 5 节、10 第 8.5 节）。
// 用法：node harmony/scripts/icons.mjs（在仓库根目录运行，需要网络）
import { mkdirSync, writeFileSync } from 'node:fs';

// 语义名 → material-symbols 图标名（不带 -outline 时优先尝试 <name>-outline）
const MAP = {
  today: 'home', courses: 'library-books', practice: 'target', me: 'person', schedule: 'calendar-month',
  assistant: 'auto-awesome', bell: 'notifications', back: 'arrow-back', forward: 'arrow-forward',
  chevronRight: 'chevron-right', chevronLeft: 'chevron-left', chevronDown: 'keyboard-arrow-down', chevronUp: 'keyboard-arrow-up',
  close: 'close', check: 'check', checkCircle: 'check-circle', wrongCircle: 'cancel', plus: 'add', more: 'more-horiz',
  search: 'search', send: 'send', stop: 'stop', mic: 'mic', camera: 'photo-camera', attach: 'attach-file',
  learn: 'menu-book', review: 'repeat', mock: 'description', mistakes: 'error', quick: 'bolt', clock: 'schedule',
  timer: 'timer', hourglass: 'hourglass-empty', flag: 'flag', trash: 'delete', undo: 'undo', retry: 'refresh',
  upload: 'upload', file: 'draft', image: 'image', phone: 'smartphone', tablet: 'tablet', laptop: 'laptop-mac',
  qr: 'qr-code-2', hint: 'lightbulb', help: 'help', warning: 'warning', info: 'info', pin: 'push-pin',
  layers: 'layers', trend: 'trending-up', list: 'checklist', grade: 'school', edit: 'edit', compose: 'edit-note',
  plugin: 'extension', key: 'key', shield: 'shield', data: 'storage', moon: 'dark-mode', sun: 'light-mode',
  gauge: 'speed', brain: 'psychology', history: 'history', grid: 'grid-view',
  panelClose: 'view-sidebar', panelOpen: 'view-sidebar', expand: 'open-in-full', download: 'download',
  logout: 'logout', eye: 'visibility', eyeOff: 'visibility-off', link: 'link', external: 'open-in-new',
  offline: 'wifi-off', play: 'play-arrow', drag: 'drag-indicator', bot: 'smart-toy', scan: 'document-scanner',
  magic: 'auto-fix-high', chat: 'chat-bubble', thread: 'sms', settings: 'settings', palette: 'palette', mail: 'mail',
};

const candidateNames = (base) => [`${base}-outline`, base];
const out = new URL('../entry/src/main/resources/base/media/', import.meta.url);
mkdirSync(out, { recursive: true });

let ok = 0;
const failed = [];
for (const [semantic, base] of Object.entries(MAP)) {
  let body = null;
  for (const name of candidateNames(base)) {
    const res = await fetch(`https://api.iconify.design/material-symbols.json?icons=${encodeURIComponent(name)}`);
    const data = await res.json();
    // material-symbols 里部分名字是别名（如 push-pin → keep），body 存在 parent 名下
    const alias = data.aliases && data.aliases[name];
    const icon = data.icons && (data.icons[name] || (alias && data.icons[alias.parent]));
    if (icon && icon.body) { body = icon.body; break; }
  }
  if (!body) { failed.push(`${semantic}(${base})`); continue; }
  const fixed = body.replaceAll('currentColor', '#000000').replaceAll('<g ', '<g fill="#000000" ');
  const svg = `<svg xmlns="http://www.w3.org/2000/svg" width="24" height="24" viewBox="0 0 24 24">${fixed}</svg>\n`;
  // 鸿蒙资源名只允许小写字母、数字、下划线：checkCircle → ic_check_circle.svg
  const snake = semantic.replace(/[A-Z]/g, (c) => `_${c.toLowerCase()}`);
  writeFileSync(new URL(`ic_${snake}.svg`, out), svg);
  ok += 1;
}
console.log(`icons written: ${ok}/${Object.keys(MAP).length}`);
if (failed.length) {
  console.error('missing:', failed.join(', '));
  process.exitCode = 1;
}
