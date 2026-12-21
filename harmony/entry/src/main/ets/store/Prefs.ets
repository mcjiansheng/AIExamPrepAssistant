// 本地偏好：API 地址、会话、外观、助手折叠。用 Preferences 同步读写，键名沿用 Web 端的 localStorage 键名。
import { preferences } from '@kit.ArkData';
import { common } from '@kit.AbilityKit';

class PrefsStore {
  private prefs: preferences.Preferences | null = null;
  private appCtx: common.ApplicationContext | null = null;
  cacheDirPath: string = '';

  init(context: common.UIAbilityContext): void {
    this.prefs = preferences.getPreferencesSync(context, { name: 'fullgrid' });
    this.appCtx = context.getApplicationContext();
    this.cacheDirPath = context.cacheDir;
  }

  applicationContext(): common.ApplicationContext | null {
    return this.appCtx;
  }

  getString(key: string, def: string = ''): string {
    const p = this.prefs;
    if (p === null) return def;
    const v: preferences.ValueType = p.getSync(key, def);
    if (typeof v === 'string') return v;
    return def;
  }

  getBool(key: string, def: boolean = false): boolean {
    const p = this.prefs;
    if (p === null) return def;
    const v: preferences.ValueType = p.getSync(key, def);
    if (typeof v === 'boolean') return v;
    return def;
  }

  set(key: string, value: string): void {
    const p = this.prefs;
    if (p === null) return;
    p.putSync(key, value);
    p.flush().catch(() => {});
  }

  remove(key: string): void {
    const p = this.prefs;
    if (p === null) return;
    p.deleteSync(key);
    p.flush().catch(() => {});
  }
}

export const prefs = new PrefsStore();

export const KEY_SESSION = 'fullgrid.session';
export const KEY_API_BASE = 'fullgrid.api_base';
export const KEY_ASSISTANT_COLLAPSED = 'fullgrid.assistant.collapsed';
export const KEY_APPEARANCE = 'fullgrid.appearance';
export const KEY_WELCOME_PLAYED = 'fullgrid.welcome.played';
