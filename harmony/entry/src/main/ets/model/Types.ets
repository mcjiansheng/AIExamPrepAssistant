// 与 docs/接口合同/api-v1.md 一一对应（移植自 client/src/api/types.ts）。改这里之前先改合同。

export interface Undo {
  id: string;
  label: string;
  expires_at: string;
}

export interface Change<T> {
  result: T;
  affects: string[];
  undo: Undo | null;
}

export interface JobError {
  message: string;
  retryable: boolean;
}

export interface JobResult {
  url: string | null;
}

export interface Job {
  id: string;
  kind: string;
  status: string;
  progress: number | null;
  stage: string | null;
  error: JobError | null;
  course_id: string | null;
  target_id: string;
  result: JobResult | null;
  estimate: Estimate | null;
  created_at: string;
}

export interface HealthCapabilities {
  ocr: boolean;
  speech: boolean;
}

export interface Health {
  ok: boolean;
  version: string;
  capabilities: HealthCapabilities;
  sms: string;
}

export interface DeviceInfo {
  kind: string;
  name: string;
  timezone: string;
}

export interface OnboardingState {
  ai: string | null;
  course: string | null;
}

export interface User {
  id: string;
  nickname: string;
  avatar_url: string | null;
  phone_masked: string | null;
  guest: boolean;
  school: string | null;
  major: string | null;
  timezone: string;
  onboarding: OnboardingState;
  deletion_at: string | null;
  created_at: string;
}

export interface Tokens {
  access_token: string;
  refresh_token: string;
  expires_in: number;
  user: User;
  is_new: boolean;
}

export interface QrTicket {
  id: string;
  payload: string;
  expires_at: string;
}

export interface QrStatus {
  status: string;
  tokens: Tokens | null;
}

export interface Device {
  id: string;
  kind: string;
  name: string;
  last_seen: string;
  current: boolean;
}

export interface ResumeInput {
  kind: string;
  course_id: string;
  kp_id?: string;
  session_id?: string;
  position?: number;
}

export interface Stats {
  week_minutes: number;
  streak_days: number;
}

export interface Settings {
  daily_minutes: number;
  intensity: string;
  theme: string;
  reduce_motion: string;
  briefing: boolean;
  proactive_hints: boolean;
  memory: boolean;
}

export interface DailyReminder {
  enabled: boolean;
  time: string;
}

export interface Reminders {
  daily: DailyReminder;
  exam_soon: boolean;
  jobs: boolean;
}

export interface MemoryItem {
  id: string;
  text: string;
  source: string;
  created_at: string;
}

export interface ModelPrice {
  input: number;
  output: number;
}

export interface PresetModel {
  id: string;
  name: string;
  vision: boolean;
  context_k: number;
  price: ModelPrice | null;
}

export interface Preset {
  id: string;
  name: string;
  tagline: string;
  price_tier: number;
  protocol: string;
  base_url: string;
  key_url: string;
  key_steps: string[];
  models: PresetModel[];
  default_model: string;
}

export interface Capabilities {
  chat: boolean;
  json: boolean;
  tools: boolean;
  vision: boolean;
  stream: boolean;
  context_k: number | null;
}

export interface Connection {
  id: string;
  preset_id: string | null;
  name: string;
  protocol: string;
  base_url: string;
  key_last4: string;
  status: string;
  status_message: string | null;
  checked_at: string | null;
  capabilities: Capabilities | null;
  models: string[];
}

export interface CheckStep {
  id: string;
  ok: boolean;
  message: string | null;
}

export interface CheckResult {
  connection: Connection;
  steps: CheckStep[];
}

export interface RoleBinding {
  connection_id: string;
  model: string;
}

export interface Models {
  roles: Record<string, RoleBinding | null>;
  ocr: Object;
  speech: Object;
}

export interface Estimate {
  tokens_min: number;
  tokens_max: number;
  cost_min: number | null;
  cost_max: number | null;
  needs_confirm: boolean;
}

export interface Tally {
  tokens_in: number;
  tokens_out: number;
  cost: number | null;
}

export interface TallyFeature {
  feature: string;
  tokens_in: number;
  tokens_out: number;
  cost: number | null;
}

export interface TallyCourse {
  course_id: string;
  name: string;
  tokens_in: number;
  tokens_out: number;
  cost: number | null;
}

export interface TallyPlugin {
  plugin_id: string;
  name: string;
  tokens_in: number;
  tokens_out: number;
  cost: number | null;
}

export interface DailyTokens {
  date: string;
  tokens: number;
}

export interface RecentUsage {
  id: string;
  label: string;
  course_name: string | null;
  tokens: number;
  cost: number | null;
  created_at: string;
}

export interface Usage {
  period: string;
  from: string;
  to: string;
  total: Tally;
  by_feature: TallyFeature[];
  by_course: TallyCourse[];
  by_plugin: TallyPlugin[];
  daily: DailyTokens[];
  recent: RecentUsage[];
}

export interface Limits {
  confirm_tokens: number;
  daily_tokens: number | null;
  today_tokens: number;
}

export interface TaskProgress {
  done: number;
  total: number;
}

export interface CourseReadiness {
  mastered: number;
  total: number;
}

export interface Task {
  id: string;
  course_id: string;
  date: string;
  kind: string;
  title: string;
  minutes: number;
  status: string;
  reason: string;
  moved_from: string | null;
  pinned: boolean;
  kp_ids: string[];
  session_id: string | null;
  progress: TaskProgress | null;
}

export interface Countdown {
  course_id: string;
  name: string;
  color: number;
  exam_date: string;
  days_left: number;
  urgent: boolean;
}

export interface Resume {
  kind: string;
  course_id: string;
  title: string;
  detail: string | null;
  href: string;
  updated_at: string;
  device: string | null;
}

export interface Today {
  date: string;
  briefing: string | null;
  minutes_available: number;
  minutes_planned: number;
  progress: TaskProgress;
  countdowns: Countdown[];
  resume: Resume | null;
  tasks: Task[];
  done: Task[];
  notice: string | null;
  tomorrow: Task[];
}

export interface ScheduleExam {
  course_id: string;
  name: string;
  color: number;
}

export interface ScheduleDay {
  date: string;
  minutes_available: number;
  minutes_planned: number;
  tasks: Task[];
  exams: ScheduleExam[];
}

export interface Schedule {
  from: string;
  to: string;
  daily_minutes: number;
  intensity: string;
  days: ScheduleDay[];
}

export interface Organizing {
  state: string;
  progress: number | null;
  stage: string | null;
  job_id: string | null;
  attention: string | null;
}

export interface CourseCounts {
  kps: number;
  materials: number;
  fragments: number;
  mistakes: number;
}

export interface Course {
  id: string;
  name: string;
  color: number;
  exam_date: string | null;
  days_left: number | null;
  sample: boolean;
  readiness: CourseReadiness;
  organizing: Organizing;
  counts: CourseCounts;
  daily_cap_min: number | null;
  created_at: string;
}

export interface MapCell {
  id: string;
  title: string;
  state: string;
  level: string;
  topic_id: string;
}

export interface MapChapter {
  id: string;
  title: string;
  mastered: number;
  total: number;
  kps: MapCell[];
}

export interface CourseMap {
  course_id: string;
  chapters: MapChapter[];
}

export interface KpBrief {
  id: string;
  course_id: string;
  title: string;
  state: string;
  level: string;
  chapter_title: string;
}

export interface SessionSummary {
  id: string;
  kind: string;
  course_id: string | null;
  course_name: string | null;
  title: string;
  status: string;
  created_at: string;
  finished_at: string | null;
  question_count: number;
  answered: number;
  score: number | null;
  total: number;
}

export interface CourseHome {
  course: Course;
  map: CourseMap;
  next: Task[];
  weak: KpBrief[];
  last_session: SessionSummary | null;
}

export interface Ref {
  material_id: string;
  material_title: string;
  page: number;
  quote: string | null;
}

export interface Block {
  kind: string;
  text?: string;
  ordered?: boolean;
  items?: string[];
  header?: string[];
  rows?: string[][];
  lang?: string;
  url?: string;
  alt?: string;
}

export interface KpTeacherNote {
  text: string;
  fragment_id: string;
}

export interface KpSection {
  blocks: Block[];
  refs: Ref[];
}

export interface IdTitle {
  id: string;
  title: string;
}

export interface KpDetail {
  id: string;
  course_id: string;
  title: string;
  chapter: IdTitle;
  topic: IdTitle;
  state: string;
  level: string;
  modes: string[];
  types: string[];
  teacher: KpTeacherNote[];
  sections: KpSection[];
  pages: Ref[];
  quiz: Question[];
  map: MapChapter;
  prev_id: string | null;
  next_id: string | null;
  task: KpTaskInfo | null;
  understood_at: string | null;
}

export interface KpTaskInfo {
  id: string;
  index: number;
  total: number;
}

export interface Material {
  id: string;
  course_id: string;
  title: string;
  kind: string;
  source: string;
  pages: number | null;
  status: string;
  stage: string | null;
  progress: number | null;
  kp_count: number | null;
  question_count: number;
  vision: string;
  superseded_by: string | null;
  decision: MaterialDecision | null;
  skipped_pages: number[];
  error: JobError | null;
  uploaded_at: string;
}

export interface MaterialDecisionOption {
  id: string;
  label: string;
}

export interface MaterialDecision {
  kind: string;
  text: string;
  options: MaterialDecisionOption[];
  choice: string;
}

export interface Page {
  material_id: string;
  material_title: string;
  page: number;
  total: number;
  text: string;
  image_url: string | null;
  kps: KpBrief[];
}

export interface PageThumb {
  page: number;
  title: string | null;
  thumb_url: string | null;
}

export interface FragmentKp {
  id: string;
  title: string;
  level: string;
  certainty: string;
  user_choice: boolean | null;
  included: boolean;
}

export interface Fragment {
  id: string;
  text: string;
  found: boolean;
  created_at: string;
  kps: FragmentKp[];
}

export interface Conflict {
  id: string;
  kp_id: string;
  title: string;
  text: string;
  choice: string | null;
}

export interface Focus {
  course_id: string;
  fragments: Fragment[];
  conflicts: Conflict[];
  job: Job | null;
}

export interface ExamType {
  type: string;
  count: number;
  score: number;
}

export interface ExamFormat {
  types: ExamType[];
  duration_min: number | null;
  open_book: boolean | null;
  basis: string;
}

export interface ExamFormatInput {
  types: ExamType[];
  duration_min: number | null;
  open_book: boolean | null;
}

export interface Hint {
  level: number;
  text: string;
  refs: Ref[];
}

export interface SolutionStep {
  n: number;
  blocks: Block[];
  refs: Ref[];
}

export interface RubricItem {
  id: string;
  point: string;
  score: number;
}

export interface Solution {
  answer: string;
  steps: SolutionStep[];
  rubric: RubricItem[] | null;
}

export interface Attempt {
  response: string | null;
  state: string;
  correct: boolean | null;
  score: number | null;
  marks: Record<string, string> | null;
  answered_at: string;
}

export interface QuestionOption {
  id: string;
  text: string;
}

export interface Question {
  id: string;
  bank_id: string;
  index: number;
  version: number;
  type: string;
  status: string;
  check: string;
  check_note: string | null;
  replaced: boolean;
  score: number;
  kp: IdTitle;
  course_id: string;
  stem: Block[];
  options: QuestionOption[] | null;
  refs: Ref[];
  hints: Hint[];
  peeked: boolean;
  attempt: Attempt | null;
  solution: Solution | null;
}

export interface Session {
  id: string;
  kind: string;
  course_id: string | null;
  title: string;
  status: string;
  created_at: string;
  started_at: string | null;
  finished_at: string | null;
  time_limit_min: number | null;
  position: number;
  task_id: string | null;
  job: Job | null;
  questions: Question[];
  score: number | null;
  total: number;
}

export interface MasteryChange {
  kp_id: string;
  title: string;
  from: string;
  to: string;
}

export interface AttemptResult {
  question: Question;
  mastery: MasteryChange[];
  mistake_added: boolean;
}

export interface SessionRef {
  kind: string;
  course_id: string;
  kp_id: string | null;
  count: number;
}

export interface ReviewAction {
  label: string;
  kind: string;
  kp_id: string | null;
  session: SessionRef | null;
}

export interface Review {
  text: string;
  actions: ReviewAction[];
}

export interface Result {
  session: Session;
  score: number;
  total: number;
  accuracy: number;
  duration_sec: number;
  mastery: MasteryChange[];
  chapters: MapChapter[];
  mistakes: Question[];
  review: Review | null;
  task: Task | null;
}

export interface PracticeNew {
  available: boolean;
  count: number;
  minutes: number;
  basis: string;
}

export interface PracticeHub {
  course_id: string | null;
  quick: PracticeNew;
  review: PracticeNew;
  mistakes: PracticeNew;
  mock: PracticeNew;
  history: SessionSummary[];
}

export interface Mistake {
  question: Question;
  course_id: string;
  course_name: string;
  reason: string;
  wrong_count: number;
  correct_streak: number;
  last_wrong_at: string;
}

export interface NewSession {
  kind: string;
  course_id?: string | null;
  kp_id?: string;
  question_ids?: string[];
  count?: number;
  task_id?: string;
  confirm?: boolean;
}

export interface InsightReadiness {
  date: string;
  ratio: number;
}

export interface InsightChapter {
  id: string;
  title: string;
  new: number;
  learned: number;
  shaky: number;
  mastered: number;
}

export interface InsightMinutes {
  total: number;
  learn: number;
  practice: number;
  review: number;
  mock: number;
}

export interface Insight {
  course_id: string;
  verdict: string;
  readiness: InsightReadiness[];
  chapters: InsightChapter[];
  weak: KpBrief[];
  minutes: InsightMinutes;
}

export interface Thread {
  id: string;
  course_id: string | null;
  title: string;
  kind: string;
  model: string | null;
  updated_at: string;
  preview: string | null;
}

export interface ChatContext {
  route: string;
  course_id?: string;
  kp_id?: string;
  session_id?: string;
  question_id?: string;
  material_id?: string;
  page?: number;
  selection?: string;
}

export interface ToolLabel {
  label: string;
}

export interface CardChangeRow {
  label: string;
  from: string;
  to: string;
}

export interface TemplateNode {
  type: string;
  props: Record<string, Object>;
  children?: TemplateNode[];
}

export interface Card {
  id: string;
  created_at: string;
  kind: string;
  // change / proposal / practice / explain / schedule / task / usage / connect / plugin ...
  title?: string;
  changes?: CardChangeRow[];
  affects?: string[];
  undo_id?: string | null;
  state?: string;
  href?: string | null;
  estimate?: Estimate | null;
  question?: Question;
  session_kind?: string;
  course_id?: string;
  kp_id?: string | null;
  count?: number;
  minutes?: number;
  session_id?: string | null;
  blocks?: Block[];
  refs?: Ref[];
  chapter?: MapChapter;
  days?: CardDay[];
  steps?: CardStep[];
  job_id?: string | null;
  material?: Material;
  label?: string;
  tokens?: number;
  cost?: number | null;
  reason?: string;
  plugin_id?: string;
  template?: TemplateNode;
}

export interface CardDay {
  date: string;
  tasks: Task[];
}

export interface CardStep {
  label: string;
  status: string;
}

export interface Message {
  id: string;
  role: string;
  text: string;
  created_at: string;
  tools: ToolLabel[];
  refs: Ref[];
  cards: Card[];
  memory: MemoryItem[];
  status: string;
  error: JobError | null;
}

export interface ChatEvent {
  type: string;
  message_id?: string;
  user_message_id?: string;
  delta?: string;
  id?: string;
  label?: string;
  status?: string;
  refs?: Ref[];
  card?: Card;
  item?: MemoryItem;
  code?: string;
  message?: string;
  retryable?: boolean;
  error?: ErrorBody;
}

export interface ServerEvent {
  type: string;
  areas?: string[];
  course_id?: string | null;
  job?: Job;
  session_id?: string;
  question?: Question;
  notification?: Notification;
  resume?: Resume;
}

export interface Notification {
  id: string;
  kind: string;
  title: string;
  body: string | null;
  href: string | null;
  created_at: string;
  read: boolean;
}

export interface PluginPermissions {
  read: string[];
  write: string[];
  network: string[];
  model: boolean;
}

export interface PluginCommand {
  name: string;
  description: string;
}

export interface PluginQType {
  id: string;
  name: string;
}

export interface Plugin {
  id: string;
  name: string;
  version: string;
  description: string;
  source: string;
  installed: boolean;
  enabled: boolean;
  scope: string;
  course_ids: string[];
  permissions: PluginPermissions;
  granted: boolean;
  commands: PluginCommand[];
  question_types: PluginQType[];
  cost: string;
  usage_tokens: number;
}

export interface PluginDetail extends Plugin {
  readme: string;
}

export interface UndoResult {
  ok: boolean;
  affects: string[];
  summary: string;
}

export interface ErrorBody {
  code: string;
  message: string;
  hint?: string | null;
  detail?: Object | null;
}

export interface SmsResult {
  cooldown_sec: number;
  dev_code: string | null;
}

export interface DeleteAccountResult {
  deletion_at: string;
}

export interface UnderstoodResult {
  kp: KpBrief;
  next_kp_id: string | null;
  task: Task | null;
}

export interface PageThumbList {
  pages: PageThumb[];
}

export interface PhotoLink {
  url: string;
  expires_at: string;
}

export interface HintResult {
  hint: Hint;
  question: Question;
}

export interface ReportResult {
  question: Question;
}

export interface ThreadDetail {
  thread: Thread;
  messages: Message[];
}

export interface ProposalResult {
  card: Card;
  affects: string[];
}

export interface NotificationList {
  items: Notification[];
  unread: number;
}

export interface ReadResult {
  unread: number;
}

export interface UploadResult {
  materials: Material[];
  job: Job | null;
}
