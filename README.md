# تشغيل Claude Code Self-Hosted Runner

إعداد جاهز لتشغيل [Self-hosted environments](https://code.claude.com/docs/en/self-hosted-environments) — يعني جلسات Claude Code السحابية بتشتغل على سيرفرك الخاص عن طريق runner بتديره انت.

## محتويات الـ Repo

| الملف | الوظيفة |
|---|---|
| `setup.sh` | سكريبت شامل لأجهزة Ubuntu/Debian: تسطيب كل حاجة + حفظ الـ secret + تثبيت خدمة systemd |
| `claude-runner.service` | ملف systemd جاهز (لو عايز تظبطه يدوياً) |
| `Dockerfile` | صورة Docker جاهزة للـ runner (مناسبة كمان لو بتشتغل من Windows) |
| `docker-compose.yml` | تشغيل الـ runner كـ container مع إعادة تشغيل تلقائية |
| `.gitignore` | بيمنع رفع ملف الـ secret على GitHub بالغلط |

## المتطلبات

1. **خطة Team أو Enterprise** على Claude، و account بصلاحية **Owner** يفعّل **Allow self-hosted environments** من [Cloud environments](https://claude.ai/admin-settings/cloud-environments).
2. **جهاز Linux** (Ubuntu/Debian مثلاً) أو أي جهاز يقدر يشغّل Docker. **Windows مش مدعوم كـ runner host** — استخدم Docker (Linux containers) أو WSL2.
3. اتصال HTTPS صادر إلى:
   - `api.anthropic.com`
   - `claude.ai` (وسيرفرات التحميل اللي بيحوّل ليها أثناء التسطيب)
   - git host بتاعك (github.com مثلاً)
4. **مستودع git** عام، أو مستودع خاص الجهاز يقدر يعمله clone بالـ HTTPS بدون ما يطلب credentials.
5. ساعة الجهاز مظبوطة (NTP).
6. Claude Code **v2.1.224 أو أحدث** (السكريبت بيسطبه ويتأكد من النسخة). الجلسات اللي بتستخدم Claude Tags محتاجة **v2.1.229+** و `python3` على الـ PATH — السكريبت بيسطّب python3 تلقائياً.

## الخطوة 1: أنشئ الـ Environment (من المتصفح)

1. ادخل بحساب Owner على [Cloud environments](https://claude.ai/admin-settings/cloud-environments).
2. تحت **Self-hosted environments** اضغط **New**، سمّي البيئة، واضغط **Create**.
3. في الخطوة التانية اضغط **Copy environment key** واحتفظ بالـ secret — **بيظهر مرة واحدة بس**، ومدة صلاحيتيته 365 يوم من الإنشاء.
4. الـ ID اللي بيبدأ بـ `ccpool_...` هتحتاجه لو هتبعت جلسات اختبار من CI لاحقاً.

## الخطوة 2: شغّل الـ Runner

اختار واحدة من تلات طرق:

### الطريقة أ — السكريبت الجاهز (Ubuntu/Debian) — الأسهل

```bash
git clone https://github.com/yousse7f10-tech/claude-self-hosted-runner.git
cd claude-self-hosted-runner
sudo bash setup.sh
```

السكريبت بيعمل الآتي:
1. تسطيب git + python3 + curl لو مش موجودين.
2. تسطيب Claude Code لو مش موجود.
3. التأكد إن النسخة بتدعم أمر `self-hosted-runner` (2.1.224+).
4. طلب لصق الـ secret وحفظه في `/etc/claude/environment-secret` بصلاحيات 600.
5. إنشاء مجلد العمل `/var/lib/claude-runner`.
6. تثبيت خدمة systemd باسم `claude-runner` وتشغيلها وتفعيل الإقلاع التلقائي.

راقب اللوج بعد الانتهاء:

```bash
journalctl -u claude-runner -f
```

أول إشارة نجاح هي سطر `Registered: runner_id=...`.

### الطريقة ب — يدوي (أي توزيعة Linux)

```bash
# 1) سطّب Claude Code
curl -fsSL https://claude.ai/install.sh | bash

# 2) احفظ الـ secret
sudo mkdir -p /etc/claude
sudo sh -c '(umask 077 && cat > /etc/claude/environment-secret)'
# الصق الـ secret ثم اضغط Enter ثم Ctrl-D

# 3) شغّل الـ runner (خدمة واحدة في المقدمة، تخرج بعد أول session)
claude self-hosted-runner \
  --environment-secret-file /etc/claude/environment-secret \
  --base-dir /var/lib/claude-runner
```

> للتشغيل الدائم 24/7 استخدم الطريقة أ (systemd) أو الطريقة ج (Docker).

### الطريقة ج — Docker (وده الحل المناسب لو شغال من Windows)

1. حط الـ secret في ملف اسمه `environment-secret` جوه مجلد الـ repo:

```bash
cp /path/to/secret ./environment-secret
chmod 600 environment-secret
```

2. شغّل:

```bash
docker compose up -d --build
docker compose logs -f
```

الـ secret بيتحمّل كـ Docker secret من `/run/secrets/environment-secret` — مش متخزن في الصورة ولا في environment variables.

> **تحذير:** مجلد الـ base-dir لازم يكون مخصص للـ runner بس. الـ runner بيعامل `<base-dir>/<repo-owner>/<repo>` كنسخة خاصة بيه ويمكن يعيد ضبطها أو يمسح ملفات منها. متستخدمش مجلد home بتاعك.

## الخطوة 3: ابعت أول Session

1. افتح [claude.ai/code](https://claude.ai/code) وابدأ session جديدة.
2. من قايمة الـ environments اختار البيئة اللي أنشأتها (هتظهر جنب البيئات المستضافة من Anthropic).
3. اختار مستودع عام، أو مستودع الجهاز يقدر يعمله clone بالـ HTTPS.
4. أول runner متاح هيلقط الجلسة — في اللوج هيظهر `Picked up session <session-id>` مع عدد الجلسات النشطة والسعة.

## رسالة متابعة من التيرمينال

من أي جهاز انت مسجل دخول فيه بـ `claude auth login`:

```bash
claude -p "رسالتك هنا" --cloud <session-id>
```

الـ `<session-id>` يكون الـ ID الصريح (`session_...` أو `cse_...`) أو رابط الجلسة من claude.ai/code.

## استكشاف الأخطاء

| اللوج / المشكلة | السبب والحل |
|---|---|
| `Registered: runner_id=...` | الـ runner اتصدر ومتسجل — كله تمام |
| `[runner:exit] account workload drained — exiting` | طبيعي: الـ runner بيخرج لما مفيش شغل. مع systemd أو Docker هيرجع لوحده |
| `poll auth failed` | الـ secret غلط أو اتلغي — أنشئ secret جديد من تبويب Configuration، حدّث الملف، والـ service هترجع تشتغل |
| `could not read Username for 'https://...'` | الجهاز مش قادر يعمل clone بالـ HTTPS لمستودع خاص — ضيف HTTPS credentials أو حوّل الروابط لـ SSH (شوف صفحة Deploy) |
| `Failed to read environment secret file ... EACCES` | اليوزر اللي شغّال بيه الـ runner مش قادر يقرا ملف الـ secret — ظبط الصلاحيات أو شغّل بخدمة يوزر مختلف |
| الجلسة واقفة في الـ queue | اتأكد إن اللوج فيه `Registered:` وإن حالة البيئة في صفحة الأدمن بقت **Healthy** |
| الـ runner مش لاقي يكتب في الـ base-dir | ه يخرج عند الإقلاع بخطأ بيسمّي المجلد — اتأكد إن المجلد موجود وقابل للكتابة |

## أمان الـ Secret

- **متحطش الـ secret في الكود ولا في أي commit** — ملف `.gitignore` بيمنع `environment-secret` تلقائياً.
- الـ secret بيظهر مرة واحدة عند الإنشاء، وبي expire بعد 365 يوم. لو ضاع أو حصل تشكوك في تسريب: أنشئ secret جديد من تبويب **Configuration**، وزّعه على الـ runners، وبعدين ألغي القديم. لو اشتبه في تسريب فعلي اتبع [خطوات التعامل مع تسريب محتمل](https://code.claude.com/docs/en/self-hosted-environments-deploy.md#after-a-suspected-compromise).

## توثيق رسمي

- [Self-hosted environments — نظرة عامة](https://code.claude.com/docs/en/self-hosted-environments)
- [Deploy to production](https://code.claude.com/docs/en/self-hosted-environments-deploy.md) — تحصين النشر، التحكم في الشبكة، Kubernetes/Compose
- [Customize sessions](https://code.claude.com/docs/en/self-hosted-environments-configuration.md) — wrapper scripts، hooks، MCP servers
- [Test end to end](https://code.claude.com/docs/en/self-hosted-environments-testing.md) — اختبار CI كامل
- [Identity and token verification](https://code.claude.com/docs/en/self-hosted-environments-identity.md)
- [Setup / تسطيب Claude Code](https://code.claude.com/docs/en/setup.md)
