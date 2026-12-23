# flutter_native_widget

[![pub](https://img.shields.io/pub/v/flutter_native_widget?label=flutter_native_widget)](https://pub.dev/packages/flutter_native_widget)
[![pub](https://img.shields.io/pub/v/flutter_native_widget_gen?label=flutter_native_widget_gen)](https://pub.dev/packages/flutter_native_widget_gen)
[![CI](https://github.com/OmarMahmoud-alam/flutter_native_widget/actions/workflows/ci.yml/badge.svg)](https://github.com/OmarMahmoud-alam/flutter_native_widget/actions/workflows/ci.yml)

**اعمل Home Screen Widgets لأندرويد و iOS وانت بتكتب Dart بس.**
مش هتفتح Xcode، ومش هتكتب Kotlin ولا Swift.

🌐 **موقع المشروع (English / عربي):** https://flutter-native-widget.vercel.app: الشرح، وإزاي تبدأ، والـ 18 مثال بصورهم

---

## الفكرة في دقيقة

الـ widget اللي على الشاشة الرئيسية **مش بيرسمها الأبليكيشن بتاعك**؛ بيرسمها الـ launcher
على أندرويد و SpringBoard على iOS. وهما مابيقبلوش غير وصف للشكل بلغتهم
(`RemoteViews` على أندرويد، و SwiftUI جوه Widget Extension على iOS)، فـ Flutter
مايقدرش يشتغل هناك.

الباكدج دي بتخلّيك تكتب الوصف ده بـ Dart، و `build_runner` بيحوّله لكود native حقيقي
على المنصتين:

```
widgets.dart  ──build_runner──►  Kotlin + RemoteViews XML   (Android)
   (Dart)                    └─►  SwiftUI + WidgetKit + App Intents (iOS)
                             └─►  Dart API متولّد: CounterWidget.save(count: 5)
```

## مثال كامل

```dart
@HomeScreenWidget(
  displayName: 'Counter',
  layout: NWColumn(children: [
    NWText('{count}', style: NWTextStyle(size: 44, weight: NWFontWeight.bold)),
    NWRow(spacing: 12, children: [
      NWButton.filled('−', action: NWAction.decrement('count', min: 0)),
      NWButton.filled('+', action: NWAction.increment('count')),
    ]),
  ]),
)
class Counter {
  int count = 0;
}
```

ومن الأبليكيشن:

```dart
await CounterWidget.save(count: 5);        // متولّد و typed
await CounterWidget.edit((d) => d.count += 10);
final data = await CounterWidget.read();   // data.count
CounterWidget.watch();                     // Stream للـ StreamBuilder
CounterWidget.preview();                   // شكل الـ widget جوه الأبليكيشن
```

زراير `+` و `−` بتغيّر الرقم **على الشاشة الرئيسية من غير ما الأبليكيشن يفتح**
(أندرويد، و iOS 17+).

---

## قبل ما تبدأ: مين بيعدّل إيه؟

انت بتكتب **ملف الـ widgets بس**. الباقي الأدوات بتعمله لوحدها:

| | الملفات | مين |
|---|---|---|
| **A** | `lib/widgets.dart` (أو أي اسم). أول نسخة منه، وتعديل `pubspec.yaml` و`lib/main.dart`، `init` بيعملهم | **انت** |
| **B** | `flutter_native_widget.yaml`، `ios/FNWWidgets/`، `ios/Flutter/FNWWidgets.xcconfig`، `ios/Runner.xcodeproj/project.pbxproj` (بيحفظ نسخة `.fnw-backup`)، `ios/Runner/Runner.entitlements`، `ios/Runner/AppDelegate.swift` (بين markers) | `init`، **مرة واحدة** (وكمان بيكتب أول نسخة فاضية من ملفات C) |
| **C** | `lib/widgets.fnw.dart`، `lib/home_widgets.g.dart`، `android/.../fnw/FnwWidgets.kt`، `android/.../res/**/fnw_*`، `AndroidManifest.xml` (بين markers)، `ios/FNWWidgets/FNWWidgets.swift`، `ios/Runner/FNWCallbackIntent.swift` | `build_runner`، **كل مرة**. ماتعدّلش فيها بإيدك |

### `CounterWidget` بييجي منين؟

انت **مش** بتكتبه. بتكتب class فيها الداتا وعليها `@HomeScreenWidget`، والـ generator بياخد اسمها
ويضيف عليه `Widget`:

```
class Counter   ──build_runner──►   CounterWidget   (في lib/widgets.fnw.dart)
                                       CounterData     (اللي read() بترجّعه)
```

وبيوصل لملفك عن طريق السطر `part 'widgets.fnw.dart';`. لحد ما تشغّل `build_runner` أول مرة،
الـ IDE هيعلّم بالأحمر على السطر ده وعلى `CounterWidget`، **وده طبيعي**.

---

## الخطوات

**1. ثبّت وجهّز** (مرة واحدة بس)

```bash
flutter pub add dev:flutter_native_widget_gen
dart run flutter_native_widget_gen init
```

`init` بيضيف باقي الباكدجات، ويعمل `lib/widgets.dart` فيه Counter جاهز، ويضيف
`initializeHomeWidgets()` في `main()`، ويجهّز أندرويد و iOS، ويولّد الكود. مش
بيمسح أي ملف كتبته، ولو `main()` عندك شكلها مش مألوف بيطبعلك السطور اللي تضيفها.

**2. شغّل الأبليكيشن** (`flutter run`، مش hot reload)، وضيف الـ widget من الشاشة الرئيسية.

**3. عدّل الـ widget** في `lib/widgets.dart`، وولّد تاني:

```bash
dart run build_runner build     # أو watch
```

عايز تبدأ من widget جاهزة؟ (`counter` `clock` `countdown` `photo` `progress` `quote` `tasks` `weather`)

```bash
dart run flutter_native_widget_gen add tasks
```

### الداتا: variables عادية

```dart
class NowPlaying {
  String title = '—';              // القيمة دي بتظهر لحد ما تبعت غيرها
  int plays = 0;
  bool liked = false;
  DateTime? nextAt;
  NWImagePath cover = '';          // صورة
  List<String> queue = [];         // طولها من الـ NWRepeat اللي بيعرضها
}
```

---

## الباكدج تقدر تعمل إيه؟

| الميزة | إزاي | أندرويد | iOS |
|---|---|:-:|:-:|
| Layout: أعمدة، صفوف، stack، box، gradient، borders | `NWColumn` `NWRow` `NWStack` `NWBox` | ✅ | ✅ |
| نصوص، rich text، خطوط مخصصة، أيقونات النظام | `NWText` `NWRichText` `NWIcon` | ✅ | ✅ |
| تنسيق جوه النص: `12,500` و `75%` و `18:30` | `{steps:,}` `{done:%}` `{at:HH:mm}` | ✅ | ✅ |
| زراير جاهزة | `NWButton.filled('+')` `NWButton.icon(...)` | ✅ | ✅ |
| ساعة digital و analog بتتحرك لوحدها | `NWClock` `NWAnalogClock` `NWDateText` | ✅ | ✅ |
| عدّاد تنازلي بالثانية | `NWTimer` | ✅ | ✅ |
| Progress bar و حلقات (زي Apple Fitness) | `NWProgress` `NWProgress.circular` | ✅ | ✅ |
| أزرار بتغيّر الداتا من غير فتح الأبليكيشن | `increment` `decrement` `toggle` `set` `cycle` | ✅ | iOS 17+ |
| كود Dart بيشتغل في الـ background لما تدوس زرار | `@WidgetCallback` | ✅ | iOS 17+ |
| قيم بتتغير لوحدها في مواعيد معروفة | `saveTimeline(...)` | ✅ | ✅ |
| أي Flutter widget كصورة (charts، CustomPaint) | `NWImagePath` + `render<Field>()` | ✅ | ✅ |
| قوايم بتعمل scroll | `NWList` | Android 12+ | ❌ (حد المنصة) |
| تحميل من النت والأبليكيشن مقفول | `NWRefresh(url:, values:)` | ✅ | ✅ (https) |
| كل نسخة من الـ widget باختيار مختلف (مدينة مثلًا) | `NWOption` | ✅ | iOS 17+ |
| شكل مختلف لكل مقاس | `smallLayout` `mediumLayout` `largeLayout` | ✅ | ✅ |
| Lock Screen و StandBy | `NWSize.circular` `rectangular` `inline` | — | ✅ |
| Dark mode و RTL | `NWColor('#fff', dark: '#000')` | ✅ | ✅ |

---

## المثال: 18 widget جاهزين

كلهم في [`example/lib/widgets.dart`](example/lib/widgets.dart)، والأبليكيشن في
[`example/lib/main.dart`](example/lib/main.dart) فيه زرار لكل واحد.

| # | الـ widget | بيوريك إيه |
|---|---|---|
| 1 | **Clock** | ساعة وتاريخ بيتحركوا لوحدهم + Lock Screen |
| 2 | **Watch face** | ساعة analog و digital على gradient |
| 3 | **Counter** | أزرار `+` / `−` native |
| 4 | **Tasks** | قايمة بـ checkboxes (`NWRepeat` + `toggle`) |
| 5 | **مواقيت الصلاة** | Timeline بتنقل للصلاة الجاية لوحدها |
| 6 | **Countdown** | `NWTimer` بيتحول لـ "It's time!" |
| 7 | **Now Playing** | غلاف صورة + play/pause native + prev/next بـ Dart |
| 8 | **Quick actions** | أكتر من deep link في widget واحدة |
| 9 | **Steps** | Chart مرسوم بـ Flutter كصورة |
| 10 | **Photo album** | صور في timeline بتتغير كل ساعة |
| 11 | **Activity** | حلقات progress، أيقونات، rich text، خط مخصص |
| 12 | **News** | قايمة بتعمل scroll وبتتحدث من النت |
| 13 | **Weather** | المستخدم يختار المدينة، والطقس بيتحمّل native |
| 14 | **Water** | شكل مختلف لكل مقاس، حلقة و bar، `set` و `cycle`، `NWCondition.greaterThan` |
| 15 | **Exchange rate** 🆕 | سعر العملة بالجنيه من API عام كل ساعة، وكل نسخة تختار عملتها |
| 16 | **تسبيح** 🆕 | `increment(max: 33)` native، وعند 33 callback ينقل للذكر الجاي |
| 17 | **Flashcards** 🆕 | `toggle` يقلب البطاقة، و callback يجيب الكلمة الجاية |
| 18 | **Smart home** 🆕 | callback واحد بـ `payload` لكل زرار، وبيبعت request لسيرفر |

```bash
cd example
dart run build_runner build
flutter run
```

على أندرويد استخدم زرار **Add to home screen** في الأبليكيشن. على iOS: دوسة طويلة على
الشاشة الرئيسية ← Edit ← Add Widget ← **Fnw Example**.

---

## الحدود (باختصار)

دي حدود **المنصة نفسها**، وأي باكدج تانية عندها نفس الحدود:

- ❌ مفيش أنيميشن حر، ولا فيديو، ولا GIF.
- ❌ مفيش تحديث كل ثانية غير للساعة والعدّاد.
- ❌ مفيش كتابة نص (TextField) ولا gestures غير الضغطة.
- ❌ مفيش scroll على iOS.
- ❌ مفيش صوت ولا اهتزاز من الـ widget. للتنبيه جدول notification (`flutter_local_notifications` مثلًا).
- ⚠️ iOS بيدّي ميزانية تحديثات (~40–70 في اليوم)، فاستخدم timeline.

والـ layout لازم يبقى `const` لأن الـ generator بيقراه وقت الـ build. القيم المتغيرة
بتيجي من الحقول (`{field}`) و `NWIf` و `NWRepeat`.

و `NWTimer` مبيقفش عند الصفر، بيكمّل يعدّ تصاعدي. ولو حطيت entry في الـ timeline تغيّر الشكل عند النهاية،
على أندرويد ممكن تتأخر لحد دقيقة تقريبًا من غير صلاحية exact alarms.

التفاصيل الكاملة واللي اتجرّب على أجهزة في [`STATUS.md`](STATUS.md).

---

## الـ CLI

```bash
dart run flutter_native_widget_gen init     # تجهيز المشروع مرة واحدة
dart run flutter_native_widget_gen sync     # إعادة كتابة الكود الـ native من آخر build
dart run flutter_native_widget_gen doctor   # يتأكد إن كل حاجة متوصّلة صح
dart run flutter_native_widget_gen clean    # يشيل كل اللي ضافه
```

## هيكل المشروع

| الفولدر | فيه إيه |
|---|---|
| [`packages/flutter_native_widget`](packages/flutter_native_widget/README.md) | الـ DSL (`NWColumn`, `NWText`, `NWAnalogClock`…) والـ runtime فوق `home_widget` — **الـ API reference الكامل هنا** |
| [`packages/flutter_native_widget_gen`](packages/flutter_native_widget_gen/README.md) | الـ generator والـ CLI |
| [`example`](example) | 18 widget شغّالين |
| [`website`](website) | موقع المشروع (static، بيترفع على Vercel) |
| [`STATUS.md`](STATUS.md) | اللي خلص، اللي لسه، والحدود |
| [`PLAN.md`](PLAN.md) | الخطة |
| [`docs/EVALUATION.md`](docs/EVALUATION.md) | مقارنة بالباكدجات الموجودة |

## الاختبارات

```bash
cd packages/flutter_native_widget_gen && dart test
cd packages/flutter_native_widget && flutter test
```

الـ CI بيشغّل الاختبارات + format + analyze، وبيتأكد إن الكود المتولّد محدّث، وبيعمل
build للمثال على أندرويد و iOS.

## الترخيص

[MIT](LICENSE)

## المطوّر

[عمر محمود](https://omar-mahmoud-rust.vercel.app/ar) — مطوّر Flutter. باقي الـ packages والتطبيقات على [موقعي](https://omar-mahmoud-rust.vercel.app).
