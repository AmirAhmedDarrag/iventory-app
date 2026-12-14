مجلد رفع تطبيق المندوب على Google Play
=======================================

ما في المجلد
------------
khazanti-rep-1.2.0-4.aab      الحزمة التي تُرفع (App Bundle)، موقّعة بمفتاحك
graphics/icon-512.png         الأيقونة 512×512
graphics/feature-graphic-ar.png و -en.png    الصورة العريضة 1024×500
graphics/screenshots-ar       7 صور للصفحة العربية 1080×1920، بالترتيب
graphics/screenshots-en       7 صور للصفحة الإنجليزية
text/ar و text/en             الاسم، الوصف القصير، الوصف الكامل، ملاحظات الإصدار
console/                      إجابات أسئلة Play Console
privacy-policy.html           سياسة الخصوصية بالعربية والإنجليزية
(graphics/build.py و graphics/src لإعادة عمل الصور فقط، لا تُرفع)

قبل أن تبدأ
-----------
1. افتح privacy-policy.html واكتب اسمك أو اسم شركتك وبريد الدعم مكان الأقواس [ ].
   ثم ارفعها على موقع عام. جوجل لا تقبل ملف PDF ولا صفحة تحتاج تسجيل دخول.
2. console/4-review-access.txt فيه نص جاهز يشرح لمراجع جوجل كيف يفتح التطبيق بزر التجربة،
   بدون كمبيوتر وبدون كلمة مرور. انقله كما هو.
3. إذا كان حساب المطور شخصيا وأُنشئ بعد 13 نوفمبر 2023: جوجل تطلب اختبارا مغلقا
   بـ 12 شخصا على الأقل لمدة 14 يوما متواصلة قبل النشر للعامة.

خطوات الرفع
-----------
1. play.google.com/console ثم Create app. البيانات في console/1-store-settings.txt.
2. توقيع التطبيق، وهو قرار لا يُرجع فيه بسهولة. عند أول إصدار اختر استخدام مفتاحك الحالي
   (Use a different key ثم رفع مفتاح من Java keystore)، وملفه khazanti-rep.jks في مجلد
   khazanti-signing-keys. بهذا يمكن تحديث الهواتف التي ثبّتّ عليها ملف APK من المتجر مباشرة.
   إذا تركت جوجل تنشئ مفتاحا جديدا فلا بد من حذف النسخة القديمة من كل هاتف أولا،
   وحذفها يمحو أي عملية لم تصل المخزن.
3. Test and release ثم Internal testing ثم Create new release، وارفع ملف .aab.
   جرّبه على هاتف حقيقي من المتجر قبل أي خطوة أخرى.
4. Grow users ثم Store presence ثم Main store listing: انسخ النصوص وارفع الصور.
   اجعل العربية اللغة الأساسية، ثم أضف ترجمة English (en-US).
5. Policy ثم App content: انقل الإجابات من console/2 و 3 و 4.
6. بعد نجاح الاختبار: الاختبار المغلق إن كان مطلوبا، ثم Production.

الأسماء في القوائم قد تتغير قليلا عند جوجل.

في كل تحديث قادم
-----------------
زد رقم الإصدار في apps/representative/pubspec.yaml، والرقم بعد + يجب أن يزيد كل مرة (الآن 4)، ثم:
    cd apps/representative
    flutter build appbundle --release
