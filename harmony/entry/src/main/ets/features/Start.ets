// 开始任务 / 开始练习的共用逻辑（移植自 client/src/features/practice/useStartSession.ts、today/useStartTask.ts）。
import { DeviceInfo, NewSession, Session, Task } from '../model/Types';
import { ApiError } from '../api/Http';
import { createSession } from '../api/Api';
import { data, errorText, isCompactBp, breakpoint, nav, ui } from '../store/Stores';

/** 上报给服务端的设备信息；时区固定为 Asia/Shanghai（见 README 差异说明） */
export function deviceInfo(): DeviceInfo {
  const kind = isCompactBp(breakpoint.bp) ? 'phone' : 'tablet';
  return { kind: kind, name: 'HarmonyOS 设备', timezone: 'Asia/Shanghai' };
}

/** 创建并进入一次练习；需要登录 / 连接 AI / 确认用量的情况由请求层拦截，这里不再弹提示 */
export async function startSession(input: NewSession): Promise<Session | null> {
  try {
    const s = await createSession(input);
    data.invalidate(['practice', 'today']);
    nav.go(`/session/${s.id}`);
    return s;
  } catch (err) {
    if (err instanceof ApiError && (err.code === 'needs_confirmation' || err.code === 'ai_required' || err.code === 'login_required')) {
      return null;
    }
    ui.toast(errorText(err), 'danger');
    return null;
  }
}

/**
 * 点任务卡「开始」：学习类去知识点页，已有练习的直接进作答页，模拟卷先开确认框（openMock），其余立即建练习。
 */
export function startTask(task: Task, openMock: (t: Task) => void): void {
  if (task.kind === 'learn') {
    if (task.kp_ids.length > 0) {
      let idx = 0;
      if (task.progress !== null) idx = task.progress.done;
      if (idx >= task.kp_ids.length) idx = task.kp_ids.length - 1;
      if (idx < 0) idx = 0;
      nav.go(`/c/${task.course_id}/kp/${task.kp_ids[idx]}?task=${task.id}`);
    } else {
      nav.go(`/c/${task.course_id}`);
    }
  } else if (task.session_id !== null) {
    nav.go(`/session/${task.session_id}`);
  } else if (task.kind === 'mock') {
    openMock(task);
  } else {
    let kind = 'quick';
    if (task.kind === 'review') kind = 'review';
    else if (task.kind === 'mistakes') kind = 'mistakes';
    const input: NewSession = { kind: kind, course_id: task.course_id, task_id: task.id };
    if (task.kind === 'practice') input.count = 5;
    startSession(input).catch(() => {});
  }
}

/** 模拟卷确认框里点「开始」 */
export function confirmMock(task: Task): void {
  startSession({ kind: 'mock', course_id: task.course_id, task_id: task.id }).catch(() => {});
}
