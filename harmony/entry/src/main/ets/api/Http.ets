// 请求层：统一加令牌、幂等键，统一拦截 401 / login_required / ai_required / needs_confirmation（10 第 8.3 节）。
// 传输分工：GET/POST/PUT/DELETE 与流式用 Network Kit 的 http 模块；
// PATCH 用 Remote Communication Kit 的 rcp —— http.RequestMethod 在 API 22 及以前没有 PATCH（26.0.0 才加入，见官方 http 文档），
// 而 rcp.Request 的 method 是任意字符串，可以直接传 'PATCH'。这是与 Web 端 fetch 的已知实现差异。
import { http } from '@kit.NetworkKit';
import { rcp } from '@kit.RemoteCommunicationKit';
import { util } from '@kit.ArkTS';
import { ChatEvent, ErrorBody, Estimate } from '../model/Types';
import { genId } from '../common/Format';

export type Json = Record<string, Object | null>;

export class ApiError extends Error {
  status: number;
  code: string;
  hint: string | null;
  detail: Object | null;

  constructor(status: number, code: string, message: string, hint: string | null = null, detail: Object | null = null) {
    super(message);
    this.status = status;
    this.code = code;
    this.hint = hint;
    this.detail = detail;
  }
}

export interface ClientHooks {
  accessToken: () => string | null;
  refresh: () => Promise<boolean>;
  signedOut: () => void;
  loginRequired: () => Promise<boolean>;
  aiRequired: () => Promise<boolean>;
  confirmEstimate: (estimate: Estimate) => Promise<boolean>;
  network: (online: boolean) => void;
}

let hooks: ClientHooks = {
  accessToken: () => null,
  refresh: async () => false,
  signedOut: () => {},
  loginRequired: async () => false,
  aiRequired: async () => false,
  confirmEstimate: async () => false,
  network: () => {},
};

export function configureClient(next: ClientHooks): void {
  hooks = next;
}

const DEFAULT_BASE = 'http://127.0.0.1:8765/api/v1';
let BASE = DEFAULT_BASE;

/** 只在根地址变化时生效（设置页保存后立刻用新地址） */
export function setBaseUrl(base: string): void {
  const trimmed = base.trim().replace(/\/+$/, '');
  if (trimmed === '') {
    BASE = DEFAULT_BASE;
    return;
  }
  BASE = trimmed.endsWith('/api/v1') ? trimmed : `${trimmed}/api/v1`;
}

export function apiBase(): string {
  return BASE;
}

interface RawResponse {
  status: number;
  text: string;
}

interface ErrorEnvelope {
  error?: ErrorBody;
}

interface EstimateDetail {
  estimate?: Estimate;
}

function parseFailure(res: RawResponse): ApiError {
  try {
    const env = JSON.parse(res.text) as ErrorEnvelope;
    if (env.error !== undefined) {
      const eb = env.error;
      return new ApiError(
        res.status,
        eb.code !== undefined && eb.code !== '' ? eb.code : 'internal',
        eb.message !== undefined && eb.message !== '' ? eb.message : '服务暂时没有响应，请稍后重试',
        eb.hint !== undefined ? eb.hint : null,
        eb.detail !== undefined ? eb.detail : null,
      );
    }
  } catch (e) {
    // 不是 JSON 的错误页，走兜底
  }
  return new ApiError(res.status, 'internal', '服务暂时没有响应，请稍后重试');
}

function authHeader(withJson: boolean): Record<string, string> {
  const header: Record<string, string> = {};
  if (withJson) header['Content-Type'] = 'application/json';
  const token = hooks.accessToken();
  if (token !== null && token !== '') header['Authorization'] = `Bearer ${token}`;
  return header;
}

function httpMethodOf(method: string): http.RequestMethod {
  if (method === 'POST') return http.RequestMethod.POST;
  if (method === 'PUT') return http.RequestMethod.PUT;
  if (method === 'DELETE') return http.RequestMethod.DELETE;
  return http.RequestMethod.GET;
}

async function httpOnce(method: string, path: string, body: Json | undefined, key: string | null): Promise<RawResponse> {
  const req = http.createHttp();
  try {
    const header = authHeader(body !== undefined);
    if (key !== null) header['Idempotency-Key'] = key;
    const options: http.HttpRequestOptions = {
      method: httpMethodOf(method),
      header: header,
      expectDataType: http.HttpDataType.STRING,
      usingCache: false,
      connectTimeout: 15000,
      readTimeout: 60000,
    };
    if (body !== undefined) options.extraData = JSON.stringify(body);
    const resp = await req.request(BASE + path, options);
    const text: string = typeof resp.result === 'string' ? resp.result : '';
    return { status: resp.responseCode, text: text };
  } finally {
    req.destroy();
  }
}

async function rcpOnce(method: string, path: string, body: Json | undefined, key: string | null): Promise<RawResponse> {
  const request = new rcp.Request(BASE + path);
  request.method = method;
  const header = authHeader(body !== undefined);
  if (key !== null) header['Idempotency-Key'] = key;
  request.headers = header;
  if (body !== undefined) request.content = JSON.stringify(body);
  request.configuration = {
    transfer: { timeout: { connectMs: 15000, transferMs: 60000, inactivityMs: 60000 } },
  };
  const session = rcp.createSession();
  try {
    const response = await session.fetch(request);
    const text = response.toString();
    return { status: response.statusCode, text: text !== null ? text : '' };
  } finally {
    session.close();
  }
}

async function once(method: string, path: string, body: Json | undefined, key: string | null): Promise<RawResponse> {
  if (method === 'PATCH') return rcpOnce(method, path, body, key);
  return httpOnce(method, path, body, key);
}

function withConfirm(body: Json | undefined): Json {
  const next: Json = {};
  if (body !== undefined) {
    for (const k of Object.keys(body)) next[k] = body[k];
  }
  next['confirm'] = true;
  return next;
}

async function send(method: string, path: string, body: Json | undefined, raw: boolean): Promise<RawResponse> {
  const key = method === 'POST' ? genId() : null;
  let payload: Json | undefined = body;
  for (let round = 0; round < 3; round += 1) {
    let res: RawResponse;
    try {
      res = await once(method, path, payload, key);
      hooks.network(true);
    } catch (err) {
      hooks.network(false);
      throw new ApiError(0, 'network', '网络连接中断，恢复后可以重试');
    }
    if (raw) return res;
    if (res.status >= 200 && res.status < 300) return res;
    const error = parseFailure(res);
    if (error.status === 401) {
      if (round === 0 && await hooks.refresh()) continue;
      hooks.signedOut();
      throw error;
    }
    if (error.code === 'login_required' && await hooks.loginRequired()) continue;
    if (error.code === 'ai_required' && await hooks.aiRequired()) continue;
    if (error.code === 'needs_confirmation') {
      const detail = error.detail as EstimateDetail | null;
      const estimate = detail !== null && detail !== undefined ? detail.estimate : undefined;
      if (estimate !== undefined && await hooks.confirmEstimate(estimate)) {
        payload = withConfirm(payload);
        continue;
      }
    }
    throw error;
  }
  throw new ApiError(409, 'conflict', '操作没有完成，请重试');
}

export async function req<T>(method: string, path: string, body?: Json): Promise<T> {
  const res = await send(method, path, body, false);
  if (res.text === '') return undefined as T;
  return JSON.parse(res.text) as T;
}

/** raw：非 2xx 不抛出，由调用方判断（登录刷新用，避免 401 递归） */
export async function reqRaw<T>(method: string, path: string, body?: Json): Promise<T> {
  const res = await send(method, path, body, true);
  if (res.status < 200 || res.status >= 300) throw parseFailure(res);
  if (res.text === '') return undefined as T;
  return JSON.parse(res.text) as T;
}

export async function reqVoid(method: string, path: string, body?: Json): Promise<void> {
  await send(method, path, body, false);
}

/** 上传：multipart/form-data，文件以临时路径挂在 files 字段下；其余拦截与 JSON 请求相同 */
export async function postMultipart<T>(path: string, parts: http.MultiFormData[]): Promise<T> {
  const key = genId();
  for (let round = 0; round < 3; round += 1) {
    let res: RawResponse;
    const req = http.createHttp();
    try {
      const header = authHeader(false);
      header['Content-Type'] = 'multipart/form-data';
      header['Idempotency-Key'] = key;
      const options: http.HttpRequestOptions = {
        method: http.RequestMethod.POST,
        header: header,
        multiFormDataList: parts,
        expectDataType: http.HttpDataType.STRING,
        usingCache: false,
        connectTimeout: 30000,
        readTimeout: 300000,
      };
      const resp = await req.request(BASE + path, options);
      res = { status: resp.responseCode, text: typeof resp.result === 'string' ? resp.result : '' };
      hooks.network(true);
    } catch (err) {
      hooks.network(false);
      throw new ApiError(0, 'network', '网络连接中断，恢复后可以重试');
    } finally {
      req.destroy();
    }
    if (res.status >= 200 && res.status < 300) {
      return res.text === '' ? (undefined as T) : JSON.parse(res.text) as T;
    }
    const error = parseFailure(res);
    if (error.status === 401) {
      if (round === 0 && await hooks.refresh()) continue;
      hooks.signedOut();
      throw error;
    }
    if (error.code === 'login_required' && await hooks.loginRequired()) continue;
    if (error.code === 'ai_required' && await hooks.aiRequired()) continue;
    throw error;
  }
  throw new ApiError(409, 'conflict', '操作没有完成，请重试');
}

export interface StreamHandle {
  abort: () => void;
}

interface StreamState {
  failure: ApiError | null;
  status: number;
  buffer: string;
  aborted: boolean;
  done: boolean;
}

/** 流式 NDJSON（助手消息）：逐行解析后回调 onEvent；结束回调 onDone，失败（含错误块）回调 onError */
export function streamNdjson(path: string, body: Json, onEvent: (ev: ChatEvent) => void, onError: (err: ApiError) => void,
  onDone: () => void): StreamHandle {
  const st: StreamState = { failure: null, status: 0, buffer: '', aborted: false, done: false };
  let active: http.HttpRequest | null = null;

  const finish = (fn: () => void): void => {
    if (st.done) return;
    st.done = true;
    fn();
  };

  const handleLine = (line: string): void => {
    if (line.length === 0) return;
    let ev: ChatEvent;
    try {
      ev = JSON.parse(line) as ChatEvent;
    } catch (e) {
      return;
    }
    if (ev.error !== undefined) {
      const eb = ev.error;
      const code = eb.code !== undefined && eb.code !== '' ? eb.code : 'conflict';
      const message = eb.message !== undefined && eb.message !== '' ? eb.message : '操作没有完成，请重试';
      st.failure = new ApiError(
        st.status >= 400 ? st.status : 409,
        code,
        message,
        eb.hint !== undefined ? eb.hint : null,
        eb.detail !== undefined ? eb.detail : null,
      );
      return;
    }
    if (ev.type !== undefined && !st.aborted) onEvent(ev);
  };

  const consume = (text: string): void => {
    st.buffer += text;
    let idx = st.buffer.indexOf('\n');
    while (idx >= 0) {
      handleLine(st.buffer.slice(0, idx).trim());
      st.buffer = st.buffer.slice(idx + 1);
      idx = st.buffer.indexOf('\n');
    }
  };

  const run = async (round: number): Promise<void> => {
    if (round > 0) {
      st.failure = null;
      st.buffer = '';
      st.status = 0;
    }
    const req = http.createHttp();
    active = req;
    const decoder = util.TextDecoder.create('utf-8');
    const header = authHeader(true);
    header['Idempotency-Key'] = genId();
    req.on('dataReceive', (data: ArrayBuffer) => {
      if (st.aborted || st.done) return;
      consume(decoder.decodeToString(new Uint8Array(data), { stream: true }));
    });
    const options: http.HttpRequestOptions = {
      method: http.RequestMethod.POST,
      header: header,
      extraData: JSON.stringify(body),
      expectDataType: http.HttpDataType.STRING,
      usingCache: false,
      connectTimeout: 15000,
      readTimeout: 600000,
    };
    let retry = false;
    try {
      const status = await req.requestInStream(BASE + path, options);
      st.status = status;
      hooks.network(true);
      if (st.buffer.trim().length > 0) {
        handleLine(st.buffer.trim());
        st.buffer = '';
      }
      if (st.aborted) {
        finish(onDone);
      } else if (status >= 200 && status < 300) {
        const failure = st.failure;
        if (failure !== null) finish(() => onError(failure));
        else finish(onDone);
      } else {
        const failure = st.failure !== null ? st.failure : new ApiError(status, 'internal', '服务暂时没有响应，请稍后重试');
        if (round === 0 && status === 401 && await hooks.refresh()) {
          retry = true;
        } else if (failure.code === 'login_required' && await hooks.loginRequired()) {
          retry = true;
        } else if (failure.code === 'ai_required' && await hooks.aiRequired()) {
          retry = true;
        } else {
          finish(() => onError(failure));
        }
      }
    } catch (err) {
      if (st.aborted) {
        finish(onDone);
      } else {
        hooks.network(false);
        finish(() => onError(new ApiError(0, 'network', '网络连接中断，恢复后可以重试')));
      }
    } finally {
      if (active === req) active = null;
      try {
        req.off('dataReceive');
      } catch (e) {
        // 已销毁时忽略
      }
      req.destroy();
    }
    if (retry && !st.done && !st.aborted) {
      await run(round + 1);
    }
  };

  run(0);
  return {
    abort: () => {
      st.aborted = true;
      const req = active;
      if (req !== null) {
        try {
          req.destroy();
        } catch (e) {
          // 已结束
        }
      }
    },
  };
}
