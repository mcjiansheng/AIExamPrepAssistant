// 服务端事件流（GET /events，SSE）：断线按 1s→30s 退避重连，重连成功后补刷一次缓存（同 Web 端 events.ts）。
// Web 端用浏览器自带的 EventSource；鸿蒙没有 EventSource，用 http.requestInStream 读文本流并自己切行。
import { http } from '@kit.NetworkKit';
import { util } from '@kit.ArkTS';
import { ServerEvent } from '../model/Types';
import { apiBase } from './Http';

export interface EventsCallbacks {
  onEvent: (ev: ServerEvent) => void;
  /** 断线后重连成功（延迟曾大于 1s）：补刷一次可能错过的数据 */
  onReconnect: () => void;
  /** 连接返回 401：由上层刷新令牌后重新连接 */
  onAuthLost: () => void;
}

export function connectEvents(token: string, cb: EventsCallbacks): () => void {
  let closed = false;
  let delay = 1000;
  let timer = -1;
  let current: http.HttpRequest | null = null;

  const cleanup = (req: http.HttpRequest): void => {
    try {
      req.off('dataReceive');
      req.off('headersReceive');
    } catch (e) {
      // 已销毁时忽略
    }
    req.destroy();
  };

  const schedule = (): void => {
    if (closed) return;
    delay = Math.min(delay * 2, 30000);
    timer = setTimeout(() => {
      timer = -1;
      open();
    }, delay);
  };

  const open = async (): Promise<void> => {
    if (closed) return;
    const req = http.createHttp();
    current = req;
    const decoder = util.TextDecoder.create('utf-8');
    let opened = false;
    let lineBuf = '';

    const consume = (text: string): void => {
      lineBuf += text;
      let idx = lineBuf.indexOf('\n');
      while (idx >= 0) {
        const line = lineBuf.slice(0, idx).trim();
        lineBuf = lineBuf.slice(idx + 1);
        if (line.startsWith('data:')) {
          const data = line.slice(5).trim();
          if (data.length > 0) {
            try {
              cb.onEvent(JSON.parse(data) as ServerEvent);
            } catch (e) {
              // 忽略不认识的事件
            }
          }
        }
        idx = lineBuf.indexOf('\n');
      }
    };

    req.on('dataReceive', (data: ArrayBuffer) => {
      if (closed) return;
      consume(decoder.decodeToString(new Uint8Array(data), { stream: true }));
    });
    req.on('headersReceive', () => {
      if (closed || opened) return;
      opened = true;
      if (delay > 1000) cb.onReconnect();
      delay = 1000;
    });
    const header: Record<string, string> = { 'Accept': 'text/event-stream' };
    const options: http.HttpRequestOptions = {
      method: http.RequestMethod.GET,
      header: header,
      usingCache: false,
      connectTimeout: 15000,
      readTimeout: 0,
    };
    let status = 0;
    try {
      status = await req.requestInStream(`${apiBase()}/events?access_token=${encodeURIComponent(token)}`, options);
    } catch (err) {
      status = -1;
    }
    if (closed) {
      cleanup(req);
      return;
    }
    cleanup(req);
    current = null;
    if (status === 401) {
      cb.onAuthLost();
      return;
    }
    schedule();
  };

  open();
  return () => {
    closed = true;
    if (timer !== -1) {
      clearTimeout(timer);
      timer = -1;
    }
    const req = current;
    current = null;
    if (req !== null) {
      try {
        req.destroy();
      } catch (e) {
        // 已结束
      }
    }
  };
}
