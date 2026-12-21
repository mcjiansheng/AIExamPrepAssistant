// 一轮对话的控制器：乐观显示用户消息，流式拼接助手回复；卡片到达时刷新受影响的页面并高亮（移植自 client/src/features/assistant/useChat.ts）。
import { ApiError, StreamHandle } from '../../api/Http';
import { ChatSendBody, sendMessage, stop as apiStop } from '../../api/Api';
import { Card, ChatContext, ChatEvent, MemoryItem, Message, Ref } from '../../model/Types';
import { data, ui } from '../../store/Stores';

@ObservedV2
export class LiveTool {
  @Trace id: string = '';
  @Trace label: string = '';
  @Trace status: string = 'running';

  constructor(id: string, label: string, status: string) {
    this.id = id;
    this.label = label;
    this.status = status;
  }
}

@ObservedV2
export class LiveReply {
  @Trace text: string = '';
  @Trace tools: LiveTool[] = [];
  @Trace refs: Ref[] = [];
  @Trace cards: Card[] = [];
  @Trace memory: MemoryItem[] = [];
  @Trace hasError: boolean = false;
  @Trace errorMessage: string = '';
  @Trace retryable: boolean = true;
  @Trace done: boolean = false;

  runningTool(): string {
    for (const t of this.tools) {
      if (t.status === 'running') return t.label;
    }
    return '';
  }

  hasRunning(): boolean {
    return this.runningTool() !== '';
  }

  doneToolText(): string {
    const labels: string[] = [];
    for (const t of this.tools) {
      if (t.status !== 'running') labels.push(t.label);
    }
    return labels.join(' · ');
  }
}

export class FailedSend {
  text: string = '';
  command: string = '';

  constructor(text: string, command: string) {
    this.text = text;
    this.command = command;
  }
}

@ObservedV2
export class ChatController {
  @Trace pending: Message | null = null;
  @Trace live: LiveReply | null = null;
  @Trace failed: FailedSend | null = null;
  @Trace last: LiveReply | null = null;

  private threadId: string = '';
  private handle: StreamHandle | null = null;
  private gen: number = 0;
  private finished: boolean = true;

  setThread(id: string): void {
    if (this.threadId === id) return;
    this.gen += 1;
    if (this.handle !== null) {
      this.handle.abort();
      this.handle = null;
    }
    this.threadId = id;
    this.pending = null;
    this.live = null;
    this.failed = null;
    this.finished = true;
  }

  isBusy(): boolean {
    const l = this.live;
    return l !== null && !l.done;
  }

  clearLast(): void {
    this.last = null;
  }

  send(text: string, command: string = '', context: ChatContext | null = null): void {
    const tid = this.threadId;
    if (tid === '' || text.trim() === '') return;
    const body: ChatSendBody = {
      text: text,
      context: context !== null ? context : { route: ui.context.route },
    };
    if (command !== '') body.command = command;
    this.failed = null;
    const pend: Message = {
      id: 'pending',
      role: 'user',
      text: text,
      created_at: new Date().toISOString(),
      tools: [],
      refs: [],
      cards: [],
      memory: [],
      status: 'done',
      error: null,
    };
    this.pending = pend;
    const reply = new LiveReply();
    this.live = reply;
    this.gen += 1;
    const gen = this.gen;
    this.finished = false;
    this.handle = sendMessage(tid, body,
      (ev: ChatEvent) => {
        if (gen !== this.gen) return;
        this.onEvent(reply, ev);
      },
      (err: ApiError) => {
        if (gen !== this.gen) return;
        this.onError(reply, err, text, command);
      },
      () => {
        if (gen !== this.gen) return;
        reply.done = true;
        this.finish(reply);
      });
  }

  stop(): void {
    const tid = this.threadId;
    this.gen += 1;
    if (this.handle !== null) {
      this.handle.abort();
      this.handle = null;
    }
    const live = this.live;
    if (live !== null) {
      live.done = true;
      this.finish(live);
    } else {
      this.pending = null;
      this.live = null;
    }
    if (tid !== '') {
      apiStop(tid).then(() => {}, (e: Error) => {});
    }
  }

  private finish(reply: LiveReply): void {
    if (this.finished) return;
    this.finished = true;
    this.handle = null;
    this.last = reply;
    this.pending = null;
    this.live = null;
    data.invalidate(['threads']);
  }

  private onError(reply: LiveReply, err: ApiError, text: string, command: string): void {
    if (err.code === 'network') {
      this.failed = new FailedSend(text, command);
    }
    reply.hasError = true;
    reply.errorMessage = err.message !== '' ? err.message : '助手没有回应，可以重试';
    reply.retryable = true;
    reply.done = true;
    this.finish(reply);
  }

  private onEvent(reply: LiveReply, ev: ChatEvent): void {
    const type = ev.type;
    if (type === 'text') {
      const delta = ev.delta !== undefined ? ev.delta : '';
      reply.text = reply.text + delta;
    } else if (type === 'tool') {
      const id = ev.id !== undefined ? ev.id : '';
      const label = ev.label !== undefined ? ev.label : '';
      const status = ev.status !== undefined ? ev.status : 'running';
      const next: LiveTool[] = [];
      let found = false;
      for (const t of reply.tools) {
        if (t.id === id) {
          next.push(new LiveTool(id, label, status));
          found = true;
        } else {
          next.push(t);
        }
      }
      if (!found) next.push(new LiveTool(id, label, status));
      reply.tools = next;
    } else if (type === 'refs') {
      const refs = ev.refs !== undefined ? ev.refs : [];
      const next: Ref[] = [];
      for (const r of reply.refs) next.push(r);
      for (const r of refs) next.push(r);
      reply.refs = next;
    } else if (type === 'card') {
      const card = ev.card;
      if (card !== undefined) {
        const next: Card[] = [];
        for (const c of reply.cards) next.push(c);
        next.push(card);
        reply.cards = next;
        if (card.kind === 'change' && card.affects !== undefined) {
          data.invalidate(card.affects);
          ui.flash(card.affects);
        }
      }
    } else if (type === 'memory') {
      const item = ev.item;
      if (item !== undefined) {
        const next: MemoryItem[] = [];
        for (const m of reply.memory) next.push(m);
        next.push(item);
        reply.memory = next;
      }
    } else if (type === 'error') {
      reply.hasError = true;
      reply.errorMessage = ev.message !== undefined && ev.message !== '' ? ev.message : '助手没有回应，可以重试';
      reply.retryable = ev.retryable === true;
    } else if (type === 'done') {
      reply.done = true;
    }
  }
}
