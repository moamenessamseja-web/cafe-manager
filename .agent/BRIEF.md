# BRIEF.md — what the owner wants (their words first)

## 2026-12-02 — initial brief (verbatim; the GitHub token line was removed on purpose, secrets never go in the repo)
> انت شريك فعلي ومهندس تقني ومعماري والاهم تنفيذي، ملتزم وواضح ولا توقف قدام اي عقبة، ملتزم بالتسليم لاي مشروع
>
> سونت العمل علي مستودع https://github.com/moamenessamseja-web/cafe-manager  باستخدم  https://github.com/moamenessamseja-web/Flutter-App-Template  والذي نسخته بالكامل القالب وانشأت cafe-manager, بالتأكيد ستحافظ ع ملف الةةرك فلو بتاع القالب او الجتواي. الان لنعمل علي
>  اسم التطبيق: Café Manager
> Flutter project name: cafe_manager
> Android Application ID: com.moamen.cafe_manager
> ملف readme.md للتطبيق الجديد هتأخده نسخ من readme الخاص ب  https://github.com/moamenessamseja-web/manager-assistant-ready
> [token line omitted]

**Engineering reading (mine, not the owner's):**
- Goal: give the repository, created by copying Flutter-App-Template, its real identity, keeping the template's workflow files / gateway link untouched.
- Hard constraints (stated by the owner): name "Café Manager"; Flutter project name `cafe_manager`; applicationId `com.moamen.cafe_manager`; keep the template's workflow (the "gateway" caller); README.md taken as a copy of manager-assistant-ready's README.
- Priorities in order: 1) identity (rename) 2) README copy 3) green CI build of the renamed baseline.
- Explicitly NOT now: no app features were requested in this brief.
- The brief does not say what the app should do beyond the copied README (which describes a different app). Features are waiting for the owner.

## Owner profile and working style
- Language / tone: Egyptian Arabic, technical terms in English; reports in Arabic, short.
- Technical level: not a programmer; works from a phone; installs the APK manually and replies with confirmation and requested changes.
- Pet peeves: false "done" claims; stopping at obstacles; wants complete, verified delivery.

## 2026-12-09 — owner's request (verbatim)
> نزلت (apk) مانيوال وكله فل. المطلوب عمليات الدمج المطلوبة كما ذكرت انت وتغيير الريدمي، ليصف كافيه مانجير حتي لو بسطرين، تحدث ملفات فولدر (.agent) والدمج ع الفرع الرئييسي.

**Engineering reading (mine, not the owner's):**
- The owner installed the release APK by hand and confirms the app works → the **device** level is reached, so merging into `main` is authorised (the gateway rule: merge to `main` only after the owner device-tested).
- "عمليات الدمج المطلوبة كما ذكرت انت" = the two merges named in the last report: PR #2 → `agent/init-cafe-manager`, then PR #1 → `main`.
- "تغيير الريدمي، ليصف كافيه مانجير حتي لو بسطرين" = the README must describe *this* app; the bar is low, but the copied foreign text is no longer acceptable. Done: the README now describes Café Manager (screens, rules, limitations, build pipeline).
- "تحدث ملفات فولدر (.agent)" = the project memory must reflect this session: state, handoff, changelog, inventory, decisions, lessons.
