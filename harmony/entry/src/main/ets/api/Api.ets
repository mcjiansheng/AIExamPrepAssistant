// 每个接口一个函数，路径和类型照抄 client/src/api/endpoints.ts（即 docs/接口合同/api-v1.md）。
// 带可选字段的请求体由调用方组 Json；多字段的固定结构（ResumeInput、Reminders、NewSession、ExamFormat）在这里转换成 Json。
import { http } from '@kit.NetworkKit';
import { fileIo } from '@kit.CoreFileKit';
import {
  AttemptResult, Change, ChatContext, ChatEvent, CheckResult, Connection, Course, CourseHome, CourseMap,
  DeleteAccountResult, Device, DeviceInfo, Estimate, ExamFormat, ExamFormatInput, Focus, Health, HintResult,
  Insight, Job, KpBrief, KpDetail, Limits, Material, MemoryItem, Mistake, Models, NewSession, NotificationList,
  Page, PageThumbList, PhotoLink, Plugin, PluginDetail, PracticeHub, Preset, ProposalResult, QrStatus, QrTicket,
  ReadResult, Reminders, ReportResult, ResumeInput, Result, RoleBinding, Schedule, ScheduleDay, Session, Settings,
  SmsResult, Stats, Task, Thread, ThreadDetail, Tokens, Today, UnderstoodResult, UndoResult, UploadResult, Usage,
  User,
} from '../model/Types';
import { ApiError, Json, postMultipart, req, reqRaw, reqVoid, StreamHandle, streamNdjson } from './Http';
import { prefs } from '../store/Prefs';

function query(params: Record<string, string | number | null | undefined>): string {
  const parts: string[] = [];
  for (const k of Object.keys(params)) {
    const v = params[k];
    if (v === null || v === undefined || v === '') continue;
    parts.push(`${encodeURIComponent(k)}=${encodeURIComponent(String(v))}`);
  }
  return parts.length > 0 ? `?${parts.join('&')}` : '';
}

// ---------- 通用 ----------

export function health(): Promise<Health> {
  return req<Health>('GET', '/health');
}

export function undo(id: string): Promise<UndoResult> {
  return req<UndoResult>('POST', `/undo/${id}`, {});
}

export function job(id: string): Promise<Job> {
  return req<Job>('GET', `/jobs/${id}`);
}

export function retryJob(id: string): Promise<Job> {
  return req<Job>('POST', `/jobs/${id}/retry`, {});
}

export function continueJob(id: string): Promise<Job> {
  return req<Job>('POST', `/jobs/${id}/continue`, {});
}

// ---------- 认证与账号 ----------

export function sms(phone: string): Promise<SmsResult> {
  const payload: Json = { 'phone': phone };
  return req<SmsResult>('POST', '/auth/sms', payload);
}

export function login(phone: string, code: string, device: DeviceInfo): Promise<Tokens> {
  return req<Tokens>('POST', '/auth/login', { 'phone': phone, 'code': code, 'device': device });
}

export function guest(device: DeviceInfo): Promise<Tokens> {
  return req<Tokens>('POST', '/auth/guest', { 'device': device });
}

export function qr(device: DeviceInfo): Promise<QrTicket> {
  return req<QrTicket>('POST', '/auth/qr', { 'device': device });
}

export function qrStatus(id: string): Promise<QrStatus> {
  return req<QrStatus>('GET', `/auth/qr/${id}`);
}

export function refresh(refreshToken: string): Promise<Tokens> {
  return reqRaw<Tokens>('POST', '/auth/refresh', { 'refresh_token': refreshToken });
}

export function logout(): Promise<void> {
  return reqVoid('POST', '/auth/logout', {});
}

export function me(): Promise<User> {
  return req<User>('GET', '/me');
}

export function updateMe(patch: Json): Promise<User> {
  return req<User>('PATCH', '/me', patch);
}

export function stats(): Promise<Stats> {
  return req<Stats>('GET', '/me/stats');
}

export function devices(): Promise<Device[]> {
  return req<Device[]>('GET', '/me/devices');
}

export function removeDevice(id: string): Promise<void> {
  return reqVoid('DELETE', `/me/devices/${id}`);
}

export function exportData(): Promise<Job> {
  return req<Job>('POST', '/me/export', {});
}

export function deleteAccount(): Promise<DeleteAccountResult> {
  return req<DeleteAccountResult>('DELETE', '/me');
}

export function restoreAccount(): Promise<User> {
  return req<User>('POST', '/me/restore', {});
}

export function resume(body: ResumeInput): Promise<void> {
  const payload: Json = { 'kind': body.kind, 'course_id': body.course_id };
  if (body.kp_id !== undefined) payload['kp_id'] = body.kp_id;
  if (body.session_id !== undefined) payload['session_id'] = body.session_id;
  if (body.position !== undefined) payload['position'] = body.position;
  return reqVoid('PUT', '/me/resume', payload);
}

export function feedback(kind: string, text: string, context: string | null): Promise<void> {
  return reqVoid('POST', '/feedback', { 'kind': kind, 'text': text, 'context': context });
}

// ---------- 设置 ----------

export function settings(): Promise<Settings> {
  return req<Settings>('GET', '/me/settings');
}

export function updateSettings(patch: Json): Promise<Change<Settings>> {
  return req<Change<Settings>>('PATCH', '/me/settings', patch);
}

export function reminders(): Promise<Reminders> {
  return req<Reminders>('GET', '/me/reminders');
}

export function setReminders(body: Reminders): Promise<Reminders> {
  const daily: Json = { 'enabled': body.daily.enabled, 'time': body.daily.time };
  const payload: Json = { 'daily': daily, 'exam_soon': body.exam_soon, 'jobs': body.jobs };
  return req<Reminders>('PUT', '/me/reminders', payload);
}

export function memory(): Promise<MemoryItem[]> {
  return req<MemoryItem[]>('GET', '/me/memory');
}

export function forget(id: string): Promise<void> {
  return reqVoid('DELETE', `/me/memory/${id}`);
}

export function forgetAll(): Promise<void> {
  return reqVoid('DELETE', '/me/memory');
}

// ---------- 模型 ----------

export function presets(): Promise<Preset[]> {
  return req<Preset[]>('GET', '/providers/presets');
}

export function providers(): Promise<Connection[]> {
  return req<Connection[]>('GET', '/me/providers');
}

export function addProvider(body: Json): Promise<Connection> {
  return req<Connection>('POST', '/me/providers', body);
}

export function updateProvider(id: string, patch: Json): Promise<Connection> {
  return req<Connection>('PATCH', `/me/providers/${id}`, patch);
}

export function removeProvider(id: string): Promise<void> {
  return reqVoid('DELETE', `/me/providers/${id}`);
}

export function checkProvider(id: string): Promise<CheckResult> {
  return req<CheckResult>('POST', `/me/providers/${id}/check`, {});
}

export function models(): Promise<Models> {
  return req<Models>('GET', '/me/models');
}

export function setModels(roles: Record<string, RoleBinding | null>): Promise<Models> {
  const payload: Json = { 'roles': roles };
  return req<Models>('PUT', '/me/models', payload);
}

export function usage(period: string): Promise<Usage> {
  return req<Usage>('GET', `/me/usage${query({ 'period': period })}`);
}

export function limits(): Promise<Limits> {
  return req<Limits>('GET', '/me/limits');
}

export function setLimits(patch: Json): Promise<Limits> {
  return req<Limits>('PUT', '/me/limits', patch);
}

export function estimate(body: Json): Promise<Estimate> {
  return req<Estimate>('POST', '/estimate', body);
}

// ---------- 今天与日程 ----------

export function today(): Promise<Today> {
  return req<Today>('GET', '/today');
}

export function setTodayMinutes(minutes: number): Promise<Change<Today>> {
  return req<Change<Today>>('PATCH', '/today', { 'minutes': minutes });
}

export function updateTask(id: string, patch: Json): Promise<Change<Task>> {
  return req<Change<Task>>('PATCH', `/tasks/${id}`, patch);
}

export function schedule(from?: string, to?: string): Promise<Schedule> {
  return req<Schedule>('GET', `/schedule${query({ 'from': from, 'to': to })}`);
}

export function setDayMinutes(date: string, minutes: number): Promise<Change<ScheduleDay>> {
  return req<Change<ScheduleDay>>('PATCH', `/schedule/days/${date}`, { 'minutes': minutes });
}

export function rebuildSchedule(): Promise<Change<Schedule>> {
  return req<Change<Schedule>>('POST', '/schedule/rebuild', {});
}

// ---------- 课程与知识点 ----------

export function courses(): Promise<Course[]> {
  return req<Course[]>('GET', '/courses');
}

export function createCourse(body: Json): Promise<Course> {
  return req<Course>('POST', '/courses', body);
}

export function course(cid: string): Promise<Course> {
  return req<Course>('GET', `/courses/${cid}`);
}

export function updateCourse(cid: string, patch: Json): Promise<Change<Course>> {
  return req<Change<Course>>('PATCH', `/courses/${cid}`, patch);
}

export function deleteCourse(cid: string): Promise<void> {
  return reqVoid('DELETE', `/courses/${cid}`);
}

export function courseHome(cid: string): Promise<CourseHome> {
  return req<CourseHome>('GET', `/courses/${cid}/home`);
}

export function courseMap(cid: string): Promise<CourseMap> {
  return req<CourseMap>('GET', `/courses/${cid}/map`);
}

export function kp(kid: string, taskId?: string | null): Promise<KpDetail> {
  return req<KpDetail>('GET', `/kps/${kid}${query({ 'task_id': taskId })}`);
}

export function understood(kid: string, taskId?: string | null): Promise<Change<UnderstoodResult>> {
  const payload: Json = { 'task_id': taskId !== undefined ? taskId : null };
  return req<Change<UnderstoodResult>>('POST', `/kps/${kid}/understood`, payload);
}

export function markKp(kid: string, mark: string | null): Promise<Change<KpBrief>> {
  return req<Change<KpBrief>>('POST', `/kps/${kid}/mark`, { 'mark': mark });
}

// ---------- 资料 ----------

export function materials(cid: string): Promise<Material[]> {
  return req<Material[]>('GET', `/courses/${cid}/materials`);
}

export interface PickedFile {
  name: string;
  uri: string;
  mime: string;
}

function safeName(name: string): string {
  const cleaned = name.replace(/[^\w.\-]/g, '_');
  return cleaned === '' ? 'file' : cleaned;
}

function copyToCache(uri: string, name: string): string {
  const dest = `${prefs.cacheDirPath}/up_${Date.now()}_${name}`;
  const file = fileIo.openSync(uri, fileIo.OpenMode.READ_ONLY);
  try {
    fileIo.copyFileSync(file.fd, dest);
  } finally {
    fileIo.closeSync(file);
  }
  return dest;
}

export function uploadMaterial(cid: string, files: PickedFile[], source: string): Promise<UploadResult> {
  const parts: http.MultiFormData[] = [];
  for (let i = 0; i < files.length; i += 1) {
    const f = files[i];
    const local = copyToCache(f.uri, safeName(f.name));
    parts.push({ name: 'files', contentType: f.mime, remoteFileName: f.name, filePath: local });
  }
  const sourcePart: http.MultiFormData = { name: 'source', contentType: 'text/plain', data: source };
  parts.push(sourcePart);
  return postMultipart<UploadResult>(`/courses/${cid}/materials`, parts);
}

export function setMaterialKind(mid: string, kind: string): Promise<Change<Material>> {
  return req<Change<Material>>('PATCH', `/materials/${mid}`, { 'kind': kind });
}

export function decide(mid: string, choice: string): Promise<Change<Material>> {
  return req<Change<Material>>('POST', `/materials/${mid}/decision`, { 'choice': choice });
}

export function deleteMaterial(mid: string): Promise<void> {
  return reqVoid('DELETE', `/materials/${mid}`);
}

export function pages(mid: string): Promise<PageThumbList> {
  return req<PageThumbList>('GET', `/materials/${mid}/pages`);
}

export function page(mid: string, n: number): Promise<Page> {
  return req<Page>('GET', `/materials/${mid}/pages/${n}`);
}

export function photoLink(cid: string): Promise<PhotoLink> {
  return req<PhotoLink>('POST', `/courses/${cid}/photo-link`, {});
}

// ---------- 老师重点与考试形式 ----------

export function focus(cid: string): Promise<Focus> {
  return req<Focus>('GET', `/courses/${cid}/focus`);
}

export function addFragments(cid: string, text: string, source: string = 'text'): Promise<Focus> {
  return req<Focus>('POST', `/courses/${cid}/focus/fragments`, { 'text': text, 'source': source });
}

export function deleteFragment(fid: string): Promise<Change<Focus>> {
  return req<Change<Focus>>('DELETE', `/focus/fragments/${fid}`);
}

export function includeKp(cid: string, kpId: string, include: boolean | null): Promise<Change<Focus>> {
  return req<Change<Focus>>('POST', `/courses/${cid}/focus/kps`, { 'kp_id': kpId, 'include': include });
}

export function resolveConflict(id: string, choice: string): Promise<Change<Focus>> {
  return req<Change<Focus>>('POST', `/focus/conflicts/${id}`, { 'choice': choice });
}

export function examFormat(cid: string): Promise<ExamFormat> {
  return req<ExamFormat>('GET', `/courses/${cid}/exam-format`);
}

export function setExamFormat(cid: string, body: ExamFormatInput): Promise<Change<ExamFormat>> {
  const payload: Json = { 'types': body.types, 'duration_min': body.duration_min, 'open_book': body.open_book };
  return req<Change<ExamFormat>>('PUT', `/courses/${cid}/exam-format`, payload);
}

// ---------- 练习 ----------

export function practice(courseId?: string | null): Promise<PracticeHub> {
  return req<PracticeHub>('GET', `/practice${query({ 'course_id': courseId })}`);
}

export function createSession(body: NewSession): Promise<Session> {
  const payload: Json = { 'kind': body.kind };
  if (body.course_id !== undefined) payload['course_id'] = body.course_id;
  if (body.kp_id !== undefined) payload['kp_id'] = body.kp_id;
  if (body.question_ids !== undefined) payload['question_ids'] = body.question_ids;
  if (body.count !== undefined) payload['count'] = body.count;
  if (body.task_id !== undefined) payload['task_id'] = body.task_id;
  if (body.confirm !== undefined) payload['confirm'] = body.confirm;
  return req<Session>('POST', '/sessions', payload);
}

export function session(sid: string): Promise<Session> {
  return req<Session>('GET', `/sessions/${sid}`);
}

export function setPosition(sid: string, position: number): Promise<void> {
  return reqVoid('PATCH', `/sessions/${sid}`, { 'position': position });
}

export function finish(sid: string): Promise<Result> {
  return req<Result>('POST', `/sessions/${sid}/finish`, {});
}

export function result(sid: string): Promise<Result> {
  return req<Result>('GET', `/sessions/${sid}/result`);
}

export function deleteSession(sid: string): Promise<void> {
  return reqVoid('DELETE', `/sessions/${sid}`);
}

export function attempt(qid: string, response: string | null): Promise<AttemptResult> {
  return req<AttemptResult>('POST', `/questions/${qid}/attempt`, { 'response': response });
}

export function grade(qid: string, marks: Record<string, string>): Promise<AttemptResult> {
  return req<AttemptResult>('POST', `/questions/${qid}/grade`, { 'marks': marks });
}

export function hint(qid: string, level: number): Promise<HintResult> {
  return req<HintResult>('POST', `/questions/${qid}/hint`, { 'level': level });
}

export function report(qid: string, kind: string, note: string | null): Promise<ReportResult> {
  return req<ReportResult>('POST', `/questions/${qid}/report`, { 'kind': kind, 'note': note });
}

export function mistakes(courseId?: string | null): Promise<Mistake[]> {
  return req<Mistake[]>('GET', `/mistakes${query({ 'course_id': courseId })}`);
}

export function removeMistake(bankId: string): Promise<Change<null>> {
  return req<Change<null>>('DELETE', `/mistakes/${bankId}`);
}

export function similar(bankId: string): Promise<Session> {
  return req<Session>('POST', `/mistakes/${bankId}/similar`, {});
}

// ---------- 学情 ----------

export function insight(cid: string): Promise<Insight> {
  return req<Insight>('GET', `/courses/${cid}/insight`);
}

// ---------- 助手 ----------

export function threads(): Promise<Thread[]> {
  return req<Thread[]>('GET', '/threads');
}

export function createThread(body: Json): Promise<Thread> {
  return req<Thread>('POST', '/threads', body);
}

export function updateThread(tid: string, patch: Json): Promise<Thread> {
  return req<Thread>('PATCH', `/threads/${tid}`, patch);
}

export function deleteThread(tid: string): Promise<void> {
  return reqVoid('DELETE', `/threads/${tid}`);
}

export function thread(tid: string): Promise<ThreadDetail> {
  return req<ThreadDetail>('GET', `/threads/${tid}?limit=50`);
}

export interface ChatSendBody {
  text: string;
  context: ChatContext;
  command?: string;
  attachments?: string[];
}

export function sendMessage(tid: string, body: ChatSendBody, onEvent: (ev: ChatEvent) => void,
  onError: (err: ApiError) => void, onDone: () => void): StreamHandle {
  const payload: Json = { 'text': body.text, 'context': body.context };
  if (body.command !== undefined) payload['command'] = body.command;
  if (body.attachments !== undefined) payload['attachments'] = body.attachments;
  return streamNdjson(`/threads/${tid}/messages`, payload, onEvent, onError, onDone);
}

export function stop(tid: string): Promise<void> {
  return reqVoid('POST', `/threads/${tid}/stop`, {});
}

export function resolveProposal(cardId: string, accept: boolean): Promise<ProposalResult> {
  return req<ProposalResult>('POST', `/proposals/${cardId}`, { 'accept': accept });
}

export function stopTask(jobId: string): Promise<void> {
  return reqVoid('POST', `/agent-tasks/${jobId}/stop`, {});
}

// ---------- 通知 ----------

export function notifications(): Promise<NotificationList> {
  return req<NotificationList>('GET', '/notifications?limit=50');
}

export function readNotifications(ids?: string[]): Promise<ReadResult> {
  const payload: Json = {};
  if (ids !== undefined) payload['ids'] = ids;
  return req<ReadResult>('POST', '/notifications/read', payload);
}

// ---------- 插件 ----------

export function plugins(): Promise<Plugin[]> {
  return req<Plugin[]>('GET', '/plugins');
}

export function plugin(id: string): Promise<PluginDetail> {
  return req<PluginDetail>('GET', `/plugins/${id}`);
}

export function addPlugin(url: string): Promise<Plugin> {
  return req<Plugin>('POST', '/plugins', { 'url': url });
}

export function installPlugin(id: string): Promise<Plugin> {
  return req<Plugin>('POST', `/plugins/${id}/install`, {});
}

export function updatePlugin(id: string, patch: Json): Promise<Plugin> {
  return req<Plugin>('PATCH', `/plugins/${id}`, patch);
}

export function removePlugin(id: string): Promise<void> {
  return reqVoid('DELETE', `/plugins/${id}`);
}
