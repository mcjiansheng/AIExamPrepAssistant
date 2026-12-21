// 语义色与课程色的取值（07 第 2 节）：一律通过资源取色，深色自动跟随 resources/dark。

export const COURSE_COLORS: string[] = [
  '#3A6FF7', '#7B5CF0', '#E0559A', '#1AA6B7', '#5E6AD2', '#D9734E', '#8C6E54', '#5B7083',
];

export function courseColor(n: number): string {
  const i = ((n % 8) + 8) % 8;
  return COURSE_COLORS[i];
}

/** 课程色 12% 透明底（用于图标底、色条淡色） */
export function courseTint(n: number): string {
  return `#1F${courseColor(n).slice(1)}`;
}

/** 文字/图标语义色 → 资源 */
export function toneColor(tone: string): ResourceColor {
  if (tone === 'secondary') return $r('app.color.text_secondary');
  if (tone === 'tertiary') return $r('app.color.text_tertiary');
  if (tone === 'accent') return $r('app.color.accent');
  if (tone === 'danger') return $r('app.color.danger');
  if (tone === 'success') return $r('app.color.success');
  if (tone === 'warning') return $r('app.color.warning');
  if (tone === 'onAccent') return $r('app.color.on_accent');
  return $r('app.color.text_primary');
}

export function toneBg(tone: string): ResourceColor {
  if (tone === 'accent') return $r('app.color.accent_soft');
  if (tone === 'danger') return $r('app.color.danger_soft');
  if (tone === 'success') return $r('app.color.success_soft');
  if (tone === 'warning') return $r('app.color.warning_soft');
  return $r('app.color.bg_sunken');
}

/** 掌握度描边/填充色（07 第 2.2 节） */
export function stateStroke(state: string): Resource {
  if (state === 'shaky') return $r('app.color.mastery_shaky');
  if (state === 'mastered') return $r('app.color.mastery_mastered');
  return $r('app.color.mastery_new');
}

export function stateFill(state: string): ResourceColor {
  if (state === 'shaky') return $r('app.color.mastery_shaky');
  if (state === 'mastered') return $r('app.color.mastery_mastered');
  return Color.Transparent;
}

export function isEmphasis(level: string): boolean {
  return level === 'emphasized' || level === 'conflict';
}
