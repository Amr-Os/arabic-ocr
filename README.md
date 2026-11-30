<!--
  README.md is the Arabic, right-to-left primary README.
  Keep commands, paths, and inline code inside <code dir="ltr">…</code>, and
  fenced blocks inside <div dir="ltr">…</div>, so GitHub keeps them LTR inside
  the RTL layout. English mirror: README.en.md
-->

<div dir="rtl" lang="ar">

# OCR عربي — محلي، خاص، والعربية أولاً

**العربية** | [English](README.en.md)

[![ci](https://github.com/Amr-Os/arabic-ocr/actions/workflows/ci.yml/badge.svg)](https://github.com/Amr-Os/arabic-ocr/actions/workflows/ci.yml)

أداة OCR صغيرة لنظام لينكس تقرأ **العربية أولاً** ثم الإنجليزية، وتُبقي كل شيء
على جهازك. تتعامل مع الصور وملفات PDF، وتُعيد إنتاج الجداول، وتعمل من الطرفية
أو مدير الملفات، ويمكنها اختيارياً فتح واجهة تصحيح رسومية تُصلح فيها النص
وتبني مجموعة بيانات تدريب.

- **محلي افتراضياً** — نموذج رؤية يخدمه <code dir="ltr">llama.cpp</code>، مع <code dir="ltr">tesseract</code> كبديل
  فوري. لا سحابة، لا مفاتيح API، ولا تتبّع للاستخدام.
- **يراعي العربية** — يُزال التشكيل افتراضياً (<code dir="ltr">--tashkeel</code> يبقيه)، وتُدقّق
  الحروف العربية، ويمكن إعادة ترتيب عرض الطرفية للطرفيات التي تعرض من اليسار
  إلى اليمين دون تغيير النص المحفوظ.
- **PDF بشكل أصلي** — تُصيَّر الصفحات بدقة 300 DPI، مع علامات الصفحات،
  وتحديد نطاقات، وتقسيم المخرجات، ومسار سريع اختياري للنص المضمّن.
- **الجداول** — يُعاد كل صف في سطر مستقل مع الفاصل <code dir="ltr">" | "</code> بين الأعمدة، فيبقى
  الجدول الدراسي أو الفاتورة مقروءاً.
- **حلقة تصحيح اختيارية** — يفتح X-AnyLabeling مع صناديق الأسطر المكتشفة
  ونصٍّ أولي؛ وما تحفظه يصبح بيانات مرجعية لمجموعة بيانات OCR على مستوى
  السطر.

> الواجهة الرسومية **غير** مثبّتة افتراضياً. <code dir="ltr">ocr</code> سكربت Python صغير ويعمل
> فوراً مع tesseract. إضافة الواجهة تنزّل نحو **483 ميغابايت**
> (X-AnyLabeling + نماذج PP-OCRv5 للأسطر) داخل بيئة Python معزولة.

## البدء السريع

> أدلة التثبيت التفصيلية في مجلد <code dir="ltr">docs/</code> مكتوبة بالإنجليزية حالياً.

### Arch Linux

<div dir="ltr">

```bash
sudo pacman -S --needed git python tesseract tesseract-data-ara \
    tesseract-data-eng poppler wl-clipboard zenity
git clone https://github.com/Amr-Os/arabic-ocr.git
cd arabic-ocr
./install.sh                 # CLI + Nautilus entries (no GUI download)
ocr --fast image.jpg         # works immediately, tesseract only
```

</div>

راجع [docs/install-arch.md](docs/install-arch.md)، بما في ذلك ملف <code dir="ltr">PKGBUILD</code>
الخاص بـ AUR في <code dir="ltr">packaging/aur/</code>.

### NixOS / Nix

<div dir="ltr">

```bash
# Run without installing (tesseract path works with no model setup)
nix run github:Amr-Os/arabic-ocr -- --fast image.jpg

# Or install the CLI
nix profile install github:Amr-Os/arabic-ocr
```

</div>

راجع [docs/install-nixos.md](docs/install-nixos.md) لمقتطف
<code dir="ltr">configuration.nix</code> والنماذج والواجهة الاختيارية.

### Debian / Ubuntu / توزيعات لينكس الأخرى

<div dir="ltr">

```bash
sudo apt install python3 tesseract-ocr tesseract-ocr-ara \
    tesseract-ocr-eng poppler-utils wl-clipboard zenity
git clone https://github.com/Amr-Os/arabic-ocr.git
cd arabic-ocr
./install.sh
```

</div>

<code dir="ltr">./install.sh --check</code> يفحص الاعتماديات فقط ويطبع أمر التثبيت المناسب
لتوزيعتك. لا يُنزَّل أي شيء إلا إذا طلبت ذلك.

### Windows

استخدم **WSL2** (Ubuntu) واتبع خطوات Debian. لا دعم أصلياً لنظام Windows؛
راجع [docs/windows.md](docs/windows.md).

## إضافة نموذج محلي أقوى (موصى به)

يعمل <code dir="ltr">ocr</code> افتراضياً عبر tesseract. للنصوص العربية الصعبة والجداول والأرقام
الصغيرة، وجّهه إلى نموذج رؤية GGUF يعمل تحت <code dir="ltr">llama.cpp</code>:

<div dir="ltr">

```bash
# 1. Build/install llama.cpp with multimodal support so that
#    `llama-server` and `llama-mtmd-cli` are on PATH (or set llama_bin).
# 2. Put the model files under ~/.local/share/ocr/models (default), or
#    set "model_root" in ~/.config/ocr/config.json.
#
# 3. Check:
ocr --status
ocr image.jpg
```

</div>

التخطيط المتوقع وخيارات النماذج: [docs/models.md](docs/models.md).
لا حاجة إلى أي نموذج مع <code dir="ltr">--fast</code>، وإذا فشل استدعاء النموذج يعود تلقائياً إلى
tesseract ما لم تمرّر <code dir="ltr">--no-fallback</code>.

## الاستخدام

<div dir="ltr">

```bash
ocr image.jpg                     # print text, copy to clipboard on a TTY
ocr scan.pdf                      # PDF, page by page (--- Page 3 --- markers)
ocr -o out/ scan.pdf              # write out/scan.txt
ocr -o out/ --split-pages scan.pdf # one txt per page
ocr --pages 2-7 scan.pdf          # only pages 2..7
ocr --text-layer scan.pdf         # use embedded text when present
ocr --fast scan.pdf               # tesseract only (instant)
ocr --tashkeel image.jpg          # keep Arabic diacritics
ocr --no-clip image.jpg           # do not touch the clipboard
ocr --raw image.jpg               # logical order, no terminal RTL shaping
```

</div>

تفاصيل مفيدة:

- التشغيل التفاعلي ينسخ النتيجة إلى الحافظة (<code dir="ltr">wl-copy</code> أو <code dir="ltr">xclip</code> أو
  <code dir="ltr">xsel</code>). الأنابيب وملفات <code dir="ltr">-o</code> تحتفظ دائماً بالترتيب المنطقي.
- تُعرض العربية بترتيب بصري على stdout فقط في الطرفيات التي تعرض من اليسار
  إلى اليمين؛ أما الملف والحافظة والنص الممرَّر عبر الأنبوب فتبقى بالترتيب
  المنطقي الحقيقي.
- تُصيَّر صفحات PDF بدقة 300 DPI افتراضياً (<code dir="ltr">--dpi</code>)؛ وتحتفظ الصور بتقسيم
  tesseract العادي (<code dir="ltr">--psm</code> يتجاوز ذلك).
- <code dir="ltr">--model qwen</code> (الافتراضي) أو <code dir="ltr">--model gemma</code>؛ و<code dir="ltr">--keep</code> يشغّل خادم نموذج
  مقيماً للاستخدام المتكرر، و<code dir="ltr">--off</code> يوقفه، و<code dir="ltr">--status</code> يفحصه.

## مدير الملفات

بعد <code dir="ltr">./install.sh</code>:

- Nautilus: انقر بالزر الأيمن على صورة أو PDF ← **Scripts → OCR** —
  استخراج ونسخ.
- Nautilus: انقر بالزر الأيمن ← **Scripts → OCR + تصحيح** — افتح واجهة
  التصحيح، ثم انسخ النص المحفوظ.
- «Open With → OCR» مسجّل عبر <code dir="ltr">ocr.desktop</code>.

المغلِّف هو <code dir="ltr">ocr-gui</code>؛ وتُسجَّل أخطاء التشغيل من مدير الملفات في
<code dir="ltr">~/.cache/ocr/last-error.log</code>. تُستخدم <code dir="ltr">zenity</code> للحوارات، و
<code dir="ltr">wl-clipboard</code>/<code dir="ltr">xclip</code> للحافظة.

## واجهة التصحيح الاختيارية

<div dir="ltr">

```bash
./install.sh --with-gui          # asks before the ~483 MB download
# or later:
ocr --install-gui
ocr --xal-status                 # footprint, model cache, caps
```

</div>

الواجهة هي [X-AnyLabeling](https://github.com/CVHub520/X-AnyLabeling)، وتبقى
في بيئة Python خاصة تحت <code dir="ltr">~/.local/share/ocr/xal</code>؛ ولا يستورد CLI الخاص بـ
OCR مكتبة PyQt أبداً. تحتاج Python 3.11 أو أحدث (يمكن للمثبّت استخدام <code dir="ltr">uv</code>
لجلب 3.11 إذا كانت نسخة النظام قديمة أو لم تتوافق حزمها).

سير عمل التصحيح:

<div dir="ltr">

```bash
ocr --correct scan.pdf
```

</div>

1. تُصيَّر الصفحات، وتُكتشف الأسطر (نحو 0.5 ثانية للصفحة)، وتُملأ الصناديق
   بنص OCR أولي (نموذج الرؤية للصفحات المتفرقة، وtesseract للجداول الكثيفة).
2. يفتح X-AnyLabeling. اختر صندوقاً، وحرّر **الوصف** (description)، واضغط
   **Ctrl+S**، ثم أغلق النافذة. استخدم <code dir="ltr">D</code>/<code dir="ltr">A</code> للصفحة التالية/السابقة.
3. الصفحات المحفوظة فعلاً بـ **Ctrl+S** فقط تصبح بيانات تدريب. يُطبع النص
   المحفوظ، ويُكتب اختيارياً عبر <code dir="ltr">-o</code>، ويُنسخ إلى الحافظة.

ابنِ مجموعة بيانات أسطر من الصفحات المراجَعة:

<div dir="ltr">

```bash
ocr --export-dataset ~/datasets/arabic-lines
# crops/, rec_gt.txt, labels.jsonl, dataset.json
```

</div>

تُضاف هوامش للقصاصات، ويُضاف إطار أبيض، ثم تُكبَّر مرتين. إعادة التشغيل حتمية
ومتطابقة بايتًا ببايت؛ وتُتجاهل الجلسات غير المراجَعة. استخدم
<code dir="ltr">--include-unreviewed</code> للاختبار فقط — فهو يصدّر النصوص الأولية الخام.

## الإعدادات

ملف اختياري <code dir="ltr">~/.config/ocr/config.json</code> (أو <code dir="ltr">$XDG_CONFIG_HOME/ocr/config.json</code>):

<div dir="ltr">

```json
{
  "engine": "qwen",
  "lang": "ara+eng",
  "dpi": 300,
  "tashkeel": false,
  "no_clip": false,
  "llama_bin": "/path/to/llama.cpp/build/bin",
  "model_root": "/path/to/models",
  "xal_dir": "/path/to/xal",
  "port": 18931
}
```

</div>

كل المفاتيح اختيارية. خيارات سطر الأوامر لها الأولوية؛ و<code dir="ltr">--no-tashkeel</code>
و<code dir="ltr">--clip</code> يعكسان القيم المنطقية الافتراضية. JSON غير الصالح أو محرّك غير
معروف يطبع تحذيراً ويعود إلى الإعدادات المدمجة — الإعدادات المعطوبة لا توقف
OCR أبداً.

متغيرات البيئة المتاحة: <code dir="ltr">OCR_LLAMA_BIN</code>، <code dir="ltr">OCR_MODEL_ROOT</code>، <code dir="ltr">OCR_XAL_DIR</code>،
<code dir="ltr">OCR_PORT</code>، <code dir="ltr">XDG_CONFIG_HOME</code>، <code dir="ltr">XDG_DATA_HOME</code>، <code dir="ltr">XDG_CACHE_HOME</code>.

## ما الذي يُخزَّن

| المسار | المحتويات |
| --- | --- |
| <code dir="ltr">~/.local/bin/ocr*</code> | الأوامر (<code dir="ltr">ocr</code>، <code dir="ltr">ocr-gui</code>، <code dir="ltr">ocr-xal</code>، والمساعدات) |
| <code dir="ltr">~/.cache/ocr/</code> | pid/سجل الخادم المقيم، وجلسات التصحيح، وآخر خطأ للواجهة |
| <code dir="ltr">~/.config/ocr/config.json</code> | إعدادات اختيارية |
| <code dir="ltr">~/.local/share/ocr/models/</code> | نماذج رؤية GGUF اختيارية |
| <code dir="ltr">~/.local/share/ocr/xal/</code> | بيئة الواجهة ونماذج PP-OCRv5 الاختيارية |

جلسات التصحيح مجلدات عادية تحتوي الصفحة المصيَّرة وملف X-AnyLabeling
و<code dir="ltr">session.json</code>؛ احذفها متى شئت.

## الأداء (جهاز مرجعي، 8 غيغابايت VRAM)

| المهمة | الوقت |
| --- | --- |
| tesseract، صورة أو صفحة PDF واحدة | أقل من ثانية |
| كشف أسطر PP-OCRv5، صفحة A4 بدقة 300 DPI | نحو 0.5 ثانية |
| Qwen3.5-9B لصفحة كاملة، 13 سطراً | نحو 30 ثانية |
| Qwen3.5-9B لصفحة كاملة، جدول من 67 خلية | نحو 25 ثانية |
| تهيئة نصوص التصحيح، جدول من 67 خلية | نحو دقيقتين |

عادةً يكون تحويل الصفحة كاملة أسرع من التعرف على كل سطر منفصلاً، لذلك لا
يشغّل CLI تمريرة تعرّف منفصلة على كل سطر مكتشف. يُستخدم كشف الأسطر في جلسة
التصحيح وباني مجموعة البيانات.

## استكشاف الأخطاء

- **<code dir="ltr">ocr --status</code> يقول «not running»** — هذا طبيعي. ابدأ بـ <code dir="ltr">ocr --keep</code> أو
  شغّل <code dir="ltr">ocr image.jpg</code> مباشرة؛ يُشغَّل خادم مؤقت عند الحاجة.
- **<code dir="ltr">llama-server not found</code>** — ثبّت <code dir="ltr">llama.cpp</code> أو اضبط <code dir="ltr">llama_bin</code>؛ أو
  استخدم <code dir="ltr">ocr --fast</code>.
- **<code dir="ltr">tesseract is not installed</code>** — ثبّت <code dir="ltr">tesseract</code> مع بيانات اللغة <code dir="ltr">ara</code>
  و<code dir="ltr">eng</code>.
- **لا توجد حافظة** — ثبّت <code dir="ltr">wl-clipboard</code> (Wayland) أو <code dir="ltr">xclip</code> (X11).
- **لا تظهر نافذة الواجهة** — شغّل <code dir="ltr">ocr --correct</code> من طرفية سطح مكتب، لا من
  SSH؛ يجب ضبط <code dir="ltr">DISPLAY</code> أو <code dir="ltr">WAYLAND_DISPLAY</code>. تحقق من <code dir="ltr">ocr --xal-status</code>.
- **العربية تظهر معكوسة في الطرفية** — هذا هو العرض البصري للطرفيات التي
  تعرض من اليسار إلى اليمين. استخدم <code dir="ltr">--raw</code> أو أعد التوجيه إلى ملف أو
  الصق من الحافظة.
- **خطأ PDF عن كلمة مرور** — ملفات PDF المشفّرة غير مدعومة؛ فكّ تشفيرها أولاً.

## إلغاء التثبيت

<div dir="ltr">

```bash
./uninstall.sh              # remove commands and desktop entries
./uninstall.sh --purge      # also remove sessions, config, models, GUI
```

</div>

## الترخيص

أداة OCR مرخّصة بـ MIT. الواجهة الاختيارية هي X-AnyLabeling (GPL-3.0)،
وتُثبَّت كعملية منفصلة ولا تُربط مع CLI أبداً.

بُني هذا المشروع للمستندات العربية؛ والمساهمات والمستندات بخطوط أخرى
مرحّب بها.

</div>
