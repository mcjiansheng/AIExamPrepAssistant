// 日期、时长、用量的显示（移植自 client/src/lib/format.ts，07 第 8 节）。

const WEEK: string[] = ['周日', '周一', '周二', '周三', '周四', '周五', '周六'];

export function pad2(n: number): string {
  return n < 10 ? `0${n}` : `${n}`;
}

export function parseDate(date: string): Date {
  const parts = date.slice(0, 10).split('-');
  const y = Number(parts[0]);
  const m = Number(parts[1]);
  const d = Number(parts[2]);
  return new Date(y, m - 1, d);
}

export function isoOf(d: Date): string {
  return `${d.getFullYear()}-${pad2(d.getMonth() + 1)}-${pad2(d.getDate())}`;
}

export function todayIso(): string {
  return isoOf(new Date());
}

export function addDaysIso(date: string, n: number): string {
  const d = parseDate(date);
  d.setDate(d.getDate() + n);
  return isoOf(d);
}

export function dayDiff(from: string, to: string): number {
  return Math.round((parseDate(to).getTime() - parseDate(from).getTime()) / 86400000);
}

/** 11月25日 周二 */
export function longDate(date: string): string {
  const d = parseDate(date);
  return `${d.getMonth() + 1}月${d.getDate()}日 ${WEEK[d.getDay()]}`;
}

/** 11/25 */
export function shortDate(date: string): string {
  const d = parseDate(date);
  return `${d.getMonth() + 1}/${d.getDate()}`;
}

export function weekday(date: string): string {
  return WEEK[parseDate(date).getDay()];
}

/** 今天、明天、后天、周四 */
export function relativeDay(date: string): string {
  const n = dayDiff(todayIso(), date);
  if (n === 0) return '今天';
  if (n === 1) return '明天';
  if (n === 2) return '后天';
  if (n === -1) return '昨天';
  if (n > 0 && n < 7) return weekday(date);
  return shortDate(date);
}

/** 25 分钟、1 小时 30 分 */
export function duration(minutes: number): string {
  if (minutes < 60) return `${minutes} 分钟`;
  const h = Math.floor(minutes / 60);
  const m = minutes % 60;
  return m > 0 ? `${h} 小时 ${m} 分` : `${h} 小时`;
}

export function clock(seconds: number): string {
  const s = Math.max(0, Math.floor(seconds));
  const h = Math.floor(s / 3600);
  const m = Math.floor((s % 3600) / 60);
  const r = s % 60;
  return h > 0 ? `${h}:${pad2(m)}:${pad2(r)}` : `${m}:${pad2(r)}`;
}

/** 1.2 万 */
export function tokens(n: number): string {
  if (n >= 10000) return `${(n / 10000).toFixed(n >= 100000 ? 0 : 1)} 万`;
  if (n >= 1000) return `${(n / 1000).toFixed(1)} 千`;
  return `${n}`;
}

export function money(n: number | null): string {
  if (n === null) return '—';
  return n < 0.01 && n > 0 ? '不到 ¥0.01' : `¥${n.toFixed(2)}`;
}

export function percent(ratio: number): string {
  return `${Math.round(ratio * 100)}%`;
}

/** 3 分钟前、昨天 20:10 */
export function ago(iso: string): string {
  const t = Date.parse(iso);
  const diff = (Date.now() - t) / 1000;
  if (diff < 60) return '刚刚';
  if (diff < 3600) return `${Math.floor(diff / 60)} 分钟前`;
  const d = new Date(t);
  const hm = `${pad2(d.getHours())}:${pad2(d.getMinutes())}`;
  const date = isoOf(d);
  const n = dayDiff(date, todayIso());
  if (n === 0) return `今天 ${hm}`;
  if (n === 1) return `昨天 ${hm}`;
  return `${d.getMonth() + 1}月${d.getDate()}日`;
}

export function genId(): string {
  return `${Date.now().toString(36)}-${Math.floor(Math.random() * 1000000000).toString(36)}`;
}
