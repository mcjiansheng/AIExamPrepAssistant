// 生成应用图标（07 第 9 节）：2×2 知识点地图，三格掌握绿 #24A26B，第四格不稳琥珀 #F2A93B。
//   background.png  1024×1024 纯白背景（分层图标底层）
//   foreground.png  1024×1024 透明底，居中 2×2 格子（分层图标前景，落在安全区内）
//   startIcon.png   144×144  启动页图标（白底 + 格子）
// 用法：node harmony/scripts/app_icon.mjs（在仓库根目录运行）
import { writeFileSync } from 'node:fs';
import { deflateSync } from 'node:zlib';

const MASTERED = [0x24, 0xA2, 0x6B];
const SHAKY = [0xF2, 0xA9, 0x3B];

const crcTable = (() => {
  const t = new Uint32Array(256);
  for (let n = 0; n < 256; n++) {
    let c = n;
    for (let k = 0; k < 8; k++) c = c & 1 ? 0xedb88320 ^ (c >>> 1) : c >>> 1;
    t[n] = c >>> 0;
  }
  return t;
})();
const crc32 = (buf) => {
  let c = 0xffffffff;
  for (const b of buf) c = crcTable[(c ^ b) & 0xff] ^ (c >>> 8);
  return (c ^ 0xffffffff) >>> 0;
};
const chunk = (type, data) => {
  const len = Buffer.alloc(4);
  len.writeUInt32BE(data.length);
  const td = Buffer.concat([Buffer.from(type, 'ascii'), data]);
  const crc = Buffer.alloc(4);
  crc.writeUInt32BE(crc32(td));
  return Buffer.concat([len, td, crc]);
};
const encodePng = (w, h, rgba) => {
  const ihdr = Buffer.alloc(13);
  ihdr.writeUInt32BE(w, 0);
  ihdr.writeUInt32BE(h, 4);
  ihdr[8] = 8; // bit depth
  ihdr[9] = 6; // RGBA
  const raw = Buffer.alloc((w * 4 + 1) * h);
  for (let y = 0; y < h; y++) {
    raw[y * (w * 4 + 1)] = 0;
    rgba.copy(raw, y * (w * 4 + 1) + 1, y * w * 4, (y + 1) * w * 4);
  }
  return Buffer.concat([
    Buffer.from([0x89, 0x50, 0x4e, 0x47, 0x0d, 0x0a, 0x1a, 0x0a]),
    chunk('IHDR', ihdr),
    chunk('IDAT', deflateSync(raw, { level: 9 })),
    chunk('IEND', Buffer.alloc(0)),
  ]);
};

const inRounded = (x, y, x0, y0, size, r) => {
  if (x < x0 || y < y0 || x >= x0 + size || y >= y0 + size) return false;
  const cx = Math.min(Math.max(x, x0 + r), x0 + size - r);
  const cy = Math.min(Math.max(y, y0 + r), y0 + size - r);
  return (x - cx) ** 2 + (y - cy) ** 2 <= r * r;
};

// 画 2×2 格子。withBg 为 true 时铺白底；scale 为格子区域占画布的比例（分层前景留安全区）。
const render = (size, withBg, scale) => {
  const rgba = Buffer.alloc(size * size * 4);
  const cell = size * scale / 2.22;
  const gap = cell * 0.17;
  const total = cell * 2 + gap;
  const x0 = (size - total) / 2;
  const y0 = (size - total) / 2;
  const radius = cell * 0.25;
  const cells = [
    [x0, y0, MASTERED],
    [x0 + cell + gap, y0, MASTERED],
    [x0, y0 + cell + gap, MASTERED],
    [x0 + cell + gap, y0 + cell + gap, SHAKY],
  ];
  const SS = 4;
  for (let py = 0; py < size; py++) {
    for (let px = 0; px < size; px++) {
      let r = withBg ? 255 : 0;
      let g = withBg ? 255 : 0;
      let b = withBg ? 255 : 0;
      let a = withBg ? 255 : 0;
      let hits = 0;
      let hitColor = null;
      for (let sy = 0; sy < SS; sy++) {
        for (let sx = 0; sx < SS; sx++) {
          const X = px + (sx + 0.5) / SS;
          const Y = py + (sy + 0.5) / SS;
          for (const [cx, cy, col] of cells) {
            if (inRounded(X, Y, cx, cy, cell, radius)) {
              hits++;
              hitColor = col;
              break;
            }
          }
        }
      }
      const cov = hits / (SS * SS);
      if (cov > 0) {
        if (withBg) {
          r = Math.round(255 * (1 - cov) + hitColor[0] * cov);
          g = Math.round(255 * (1 - cov) + hitColor[1] * cov);
          b = Math.round(255 * (1 - cov) + hitColor[2] * cov);
          a = 255;
        } else {
          r = hitColor[0];
          g = hitColor[1];
          b = hitColor[2];
          a = Math.round(255 * cov);
        }
      } else if (!withBg) {
        r = 255; g = 255; b = 255; a = 0;
      }
      const i = (py * size + px) * 4;
      rgba[i] = r; rgba[i + 1] = g; rgba[i + 2] = b; rgba[i + 3] = a;
    }
  }
  return encodePng(size, size, rgba);
};

const bg = render(1024, true, 0.52);
const fg = render(1024, false, 0.52);
const fgFull = render(1024, false, 0.52);
const start = render(144, true, 0.56);

const root = new URL('../', import.meta.url);
for (const base of ['AppScope/resources/base/media/', 'entry/src/main/resources/base/media/']) {
  writeFileSync(new URL(`${base}background.png`, root), bg);
  writeFileSync(new URL(`${base}foreground.png`, root), fg);
}
writeFileSync(new URL('entry/src/main/resources/base/media/startIcon.png', root), start);
void fgFull;
console.log('app icons written: background/foreground (1024) + startIcon (144)');
