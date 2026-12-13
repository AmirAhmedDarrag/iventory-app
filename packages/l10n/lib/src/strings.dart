import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

const supportedLocales = [Locale('ar'), Locale('en')];

/// Every user-visible sentence. Each entry carries both languages, so one
/// cannot be added without the other.
class Strings {
  const Strings(this.locale);
  final Locale locale;

  static Strings of(BuildContext context) => Localizations.of<Strings>(context, Strings)!;

  static const List<LocalizationsDelegate<Object>> delegates = [
    _Delegate(),
    GlobalMaterialLocalizations.delegate,
    GlobalWidgetsLocalizations.delegate,
    GlobalCupertinoLocalizations.delegate,
  ];

  String _(String ar, String en) => locale.languageCode == 'ar' ? ar : en;

  String get navDashboard => _('لوحة المتابعة', 'Dashboard');
  String get navProducts => _('المنتجات', 'Products');
  String get navStock => _('المخازن', 'Warehouses');
  String get navCustomers => _('العملاء', 'Customers');
  String get search => _('بحث بالاسم أو الكود أو الباركود', 'Search by name, code or barcode');
  String get add => _('إضافة', 'Add');
  String get edit => _('تعديل', 'Edit');
  String get addProduct => _('إضافة منتج', 'Add product');
  String get editProduct => _('تعديل منتج', 'Edit product');
  String get noProducts => _('لا توجد منتجات', 'No products');
  String get sku => _('كود الصنف', 'SKU');
  String get nameArabic => _('الاسم بالعربية', 'Arabic name');
  String get nameEnglish => _('الاسم بالإنجليزية (اختياري)', 'English name (optional)');
  String get name => _('الاسم', 'Name');
  String get category => _('التصنيف', 'Category');
  String get brand => _('الماركة', 'Brand');
  String get none => _('بدون', 'None');
  String get taxPercent => _('الضريبة %', 'Tax %');
  String get minStock => _('الحد الأدنى للمخزون (بالوحدة الأساسية)', 'Minimum stock (base units)');
  String get tracksExpiry => _('له دفعات وتاريخ صلاحية', 'Has batches and expiry dates');
  String get units => _('الوحدات والأسعار', 'Units and prices');
  String get unit => _('الوحدة', 'Unit');
  String get baseUnit => _('الوحدة الأساسية', 'Base unit');
  String get factor => _('عدد الوحدة الأساسية', 'Base units in it');
  String get barcode => _('الباركود', 'Barcode');
  String get salePrice => _('سعر البيع', 'Selling price');
  String get minSalePrice => _('أقل سعر بيع', 'Minimum price');
  String get addUnit => _('إضافة وحدة أخرى', 'Add another unit');
  String get newUnit => _('وحدة جديدة', 'New unit');
  String get symbol => _('الرمز المختصر', 'Short symbol');
  String get newCategory => _('تصنيف جديد', 'New category');
  String get newBrand => _('ماركة جديدة', 'New brand');
  String get archive => _('أرشفة', 'Archive');
  String get restoreItem => _('استعادة', 'Restore');
  String get showArchived => _('عرض المؤرشف', 'Show archived');
  String get movements => _('حركة المخزون', 'Stock movements');
  String get noMovements => _('لا توجد حركات', 'No movements');
  String get addWarehouse => _('إضافة مخزن', 'Add warehouse');
  String get warehouse => _('المخزن', 'Warehouse');
  String get warehouseCode => _('كود المخزن', 'Warehouse code');
  String get address => _('العنوان', 'Address');
  String get noWarehouses => _('أضف مخزنا للبدء', 'Add a warehouse to begin');
  String get noStock => _('المخزن فارغ', 'This warehouse is empty');
  String get receive => _('استلام من مورد', 'Receive from supplier');
  String get supplier => _('المورد', 'Supplier');
  String get newSupplier => _('مورد جديد', 'New supplier');
  String get phone => _('الهاتف', 'Phone');
  String get product => _('المنتج', 'Product');
  String get quantity => _('الكمية', 'Quantity');
  String get unitCost => _('تكلفة الوحدة', 'Cost per unit');
  String get batchNumber => _('رقم الدفعة', 'Batch number');
  String get expiryDate => _('تاريخ الصلاحية', 'Expiry date');
  String get addLine => _('إضافة الصنف', 'Add line');
  String get remove => _('حذف', 'Remove');
  String get received => _('تم الاستلام', 'Received');
  String get transfer => _('تحويل', 'Transfer');
  String get toWarehouse => _('إلى مخزن', 'To warehouse');
  String get setAside => _('عزل كتالف أو منتهي', 'Set aside as damaged or expired');
  String get writeOff => _('إعدام من الدفاتر', 'Write off');
  String get reason => _('السبب', 'Reason');
  String get condition => _('الحالة', 'Condition');
  String get bucketSellable => _('صالح للبيع', 'Sellable');
  String get bucketDamaged => _('تالف', 'Damaged');
  String get bucketExpired => _('منتهي الصلاحية', 'Expired');
  String get bucketQuarantine => _('محتجز للفحص', 'Quarantine');
  String get reserved => _('محجوز', 'Reserved');
  String get startCount => _('بدء جرد', 'Start a count');
  String get continueCount => _('متابعة الجرد', 'Continue the count');
  String get stockCount => _('جرد المخزن', 'Stock count');
  String get expected => _('المتوقع', 'Expected');
  String get counted => _('المعدود', 'Counted');
  String get postCount => _('ترحيل الجرد', 'Post the count');
  String get cancelCount => _('إلغاء الجرد', 'Cancel the count');
  String get addCustomer => _('إضافة عميل', 'Add customer');
  String get editCustomer => _('تعديل عميل', 'Edit customer');
  String get noCustomers => _('لا يوجد عملاء', 'No customers');
  String get phone2 => _('هاتف آخر', 'Second phone');
  String get creditLimit => _('حد الائتمان', 'Credit limit');
  String get representative => _('المندوب', 'Representative');
  String get balance => _('الرصيد المستحق', 'Balance due');
  String get statement => _('كشف الحساب', 'Statement');
  String get openingBalance => _('رصيد افتتاحي', 'Opening balance');
  String get noTransactions => _('لا توجد حركات مالية', 'No transactions');
  String get block => _('إيقاف التعامل', 'Block');
  String get unblock => _('إعادة التعامل', 'Unblock');
  String get blocked => _('موقوف', 'Blocked');
  String get terms => _('شروط البيع', 'Selling terms');
  String get maxDiscount => _('أقصى خصم %', 'Maximum discount %');
  String get mayOverride => _('يمكنه تغيير السعر', 'May change prices');
  String get mayCredit => _('يمكنه البيع الآجل', 'May sell on credit');
  String get salesTarget => _('هدف المبيعات الشهري', 'Monthly sales target');
  String get collectionTarget => _('هدف التحصيل الشهري', 'Monthly collection target');
  String get inventoryValue => _('قيمة المخزون بالتكلفة', 'Stock value at cost');
  String get todaySales => _('مبيعات اليوم', 'Sales today');
  String get monthSales => _('مبيعات الشهر', 'Sales this month');
  String get todayCollections => _('تحصيل اليوم', 'Collections today');
  String get pendingApprovals => _('في انتظار الاعتماد', 'Waiting for approval');
  String get activeTrips => _('رحلات نشطة', 'Active trips');
  String get lowStock => _('أصناف تحت الحد الأدنى', 'Below minimum stock');
  String get expiringSoon => _('تنتهي صلاحيتها خلال 30 يوما', 'Expiring within 30 days');
  String get nothingHere => _('لا يوجد', 'Nothing');
  String get errRequired => _('أكمل الحقول المطلوبة', 'Fill in the required fields');
  String get errDuplicate => _('القيمة مستخدمة بالفعل', 'That value is already used');
  String get errInvalid => _('قيمة غير صحيحة', 'That value is not valid');
  String get errInUse => _('لا يمكن تغييره بعد وجود حركة أو عملية مفتوحة', 'It cannot change while stock or an open operation depends on it');
  String get errStock => _('الكمية المتاحة لا تكفي', 'Not enough stock');
  String get errDenied => _('ليس لديك صلاحية', 'You are not allowed to do that');
  String get number => _('رقم', 'Number');
  String get quantityBase => _('الكمية (بالوحدة الأساسية)', 'Quantity (base units)');
  String get inBaseUnits => _('بالوحدة الأساسية', 'in base units');
  String get searchCustomers => _('بحث بالاسم أو الكود أو الهاتف', 'Search by name, code or phone');
  String get appearance => _('المظهر', 'Appearance');
  String get themeSystem => _('حسب الجهاز', 'Same as device');
  String get themeLight => _('فاتح', 'Light');
  String get themeDark => _('داكن', 'Dark');
  String get appName => _('خزانتي', 'Khazanti');
  String get username => _('اسم المستخدم', 'Username');
  String get password => _('كلمة المرور', 'Password');
  String get displayName => _('الاسم', 'Name');
  String get signIn => _('تسجيل الدخول', 'Sign in');
  String get signOut => _('تسجيل الخروج', 'Sign out');
  String get cancel => _('إلغاء', 'Cancel');
  String get save => _('حفظ', 'Save');
  String get close => _('إغلاق', 'Close');
  String get language => _('English', 'العربية');
  String get firstRunTitle => _('إعداد المالك لأول مرة', 'Create the owner account');
  String get businessName => _('اسم النشاط التجاري', 'Business name');
  String get recoveryPassphrase => _('عبارة استرداد النسخ الاحتياطية', 'Backup recovery passphrase');
  String get recoveryWarning => _('احتفظ بهذه العبارة خارج هذا الجهاز. بدونها لا يمكن فتح أي نسخة احتياطية.', 'Keep this passphrase somewhere other than this computer. Without it no backup can be opened.');
  String get recoveryConfirm => _('كتبت العبارة واحتفظت بها', 'I have written the passphrase down');
  String get create => _('إنشاء', 'Create');
  String get passwordTooShort => _('كلمة المرور 8 أحرف على الأقل', 'The password needs at least 8 characters');
  String get passphraseTooShort => _('العبارة 12 حرفا على الأقل', 'The passphrase needs at least 12 characters');
  String get requiredFields => _('أكمل كل الحقول', 'Fill in every field');
  String get badCredentials => _('اسم المستخدم أو كلمة المرور غير صحيحة', 'Wrong username or password');
  String get accountLocked => _('الحساب مقفل مؤقتا. حاول لاحقا.', 'The account is locked for a while. Try later.');
  String get usernameTaken => _('اسم المستخدم مستخدم بالفعل', 'That username is taken');
  String get codeTaken => _('كود المندوب مستخدم بالفعل', 'That representative code is taken');
  String get invalidCode => _('الكود من 1 إلى 8 حروف إنجليزية أو أرقام', 'The code is 1 to 8 letters or digits');
  String get unexpectedError => _('حدث خطأ غير متوقع', 'Something went wrong');
  String get navHome => _('الرئيسية', 'Home');
  String get navDevices => _('المندوبون والأجهزة', 'Representatives and devices');
  String get navBackup => _('النسخ الاحتياطي', 'Backup');
  String get navAudit => _('سجل المراجعة', 'Audit log');
  String get serverRunning => _('الخادم المحلي يعمل', 'The local server is running');
  String get serverStopped => _('الخادم المحلي متوقف', 'The local server is not running');
  String get serverAddress => _('العنوان', 'Address');
  String get fingerprint => _('بصمة الشهادة', 'Certificate fingerprint');
  String get noNetwork => _('لا توجد شبكة محلية. وصل هذا الجهاز بشبكة المخزن.', 'No local network. Connect this computer to the warehouse network.');
  String get addRepresentative => _('إضافة مندوب', 'Add representative');
  String get representativeCode => _('كود المندوب', 'Representative code');
  String get representatives => _('المندوبون', 'Representatives');
  String get devices => _('الأجهزة', 'Devices');
  String get noRepresentatives => _('لا يوجد مندوبون بعد', 'No representatives yet');
  String get noDevices => _('لا توجد أجهزة مقترنة', 'No paired devices');
  String get pairPhone => _('اقتران هاتف', 'Pair a phone');
  String get scanThis => _('امسح هذا الرمز من تطبيق المندوب. صالح لمدة 5 دقائق ولجهاز واحد.', 'Scan this code with the representative app. It works once, for 5 minutes.');
  String get copyCode => _('نسخ الرمز', 'Copy the code');
  String get copied => _('تم النسخ', 'Copied');
  String get approve => _('اعتماد', 'Approve');
  String get suspend => _('إيقاف مؤقت', 'Suspend');
  String get reactivate => _('إعادة التفعيل', 'Reactivate');
  String get revoke => _('إلغاء الجهاز', 'Revoke');
  String get revokeConfirm => _('إلغاء هذا الجهاز نهائي. هل تريد المتابعة؟', 'Revoking this device is permanent. Continue?');
  String get statusPending => _('في انتظار الاعتماد', 'Waiting for approval');
  String get statusActive => _('مفعل', 'Active');
  String get statusSuspended => _('موقوف مؤقتا', 'Suspended');
  String get statusRevoked => _('ملغى', 'Revoked');
  String get backupNow => _('نسخ احتياطي الآن', 'Back up now');
  String get backupFolder => _('مجلد النسخ', 'Backup folder');
  String get chooseFolder => _('اختيار مجلد', 'Choose folder');
  String get backupDone => _('تم إنشاء النسخة والتحقق منها', 'Backup created and verified');
  String get backupFailed => _('فشل النسخ الاحتياطي', 'The backup failed');
  String get noBackups => _('لا توجد نسخ احتياطية بعد', 'No backups yet');
  String get restoreLater => _('الاسترجاع من داخل البرنامج يأتي في المرحلة 9.', 'Restoring from inside the app arrives in Phase 9.');
  String get startupFailed => _('تعذر فتح البيانات', 'The data could not be opened');
  String get pairTitle => _('الاقتران بجهاز المخزن', 'Pair with the warehouse computer');
  String get scanCode => _('مسح الرمز', 'Scan the code');
  String get pasteCode => _('أو الصق الرمز', 'Or paste the code');
  String get pair => _('اقتران', 'Pair');
  String get invalidPairingCode => _('هذا ليس رمز اقتران صالحا', 'That is not a valid pairing code');
  String get confirmFingerprint => _('تأكد أن هذه البصمة مطابقة لما يظهر على جهاز المخزن', 'Check that this fingerprint matches the one on the warehouse computer');
  String get waitingApproval => _('في انتظار اعتماد مدير المخزن لهذا الهاتف', 'Waiting for the administrator to approve this phone');
  String get unreachable => _('تعذر الوصول إلى جهاز المخزن. تأكد من شبكة الواي فاي وأن البرنامج يعمل.', 'Cannot reach the warehouse computer. Check the Wi-Fi and that the program is running.');
  String get untrusted => _('الجهاز الذي رد ليس الذي اقترنت به. لم يتم إرسال أي بيانات.', 'The computer that answered is not the one you paired with. Nothing was sent.');
  String get notAuthorized => _('هذا الهاتف غير مصرح له', 'This phone is not authorized');
  String get pairingExpired => _('انتهت صلاحية الرمز. اطلب رمزا جديدا.', 'The code has expired. Ask for a new one.');
  String get connected => _('متصل بالمخزن', 'Connected to the warehouse');
  String get offline => _('تعمل دون اتصال', 'Working offline');
  String get checkConnection => _('فحص الاتصال', 'Check connection');
  String get forgetPairing => _('إلغاء الاقتران', 'Unpair this phone');
  String get forgetConfirm => _('سيحتاج الهاتف إلى رمز اقتران جديد. هل تريد المتابعة؟', 'The phone will need a new pairing code. Continue?');
  String get workLater => _('الفواتير والتحصيل والمخزون تأتي في المرحلة 5.', 'Invoices, collections and stock arrive in Phase 5.');
  String get firstSignInNeedsNetwork => _('أول تسجيل دخول يحتاج الاتصال بشبكة المخزن', 'The first sign-in needs the warehouse network');
  String get adminPlaceholder => _('تطبيق إدارة التراخيص يُبنى في المرحلة 8.', 'License administration is built in Phase 8.');
}

class _Delegate extends LocalizationsDelegate<Strings> {
  const _Delegate();

  @override
  bool isSupported(Locale locale) => const ['ar', 'en'].contains(locale.languageCode);

  @override
  Future<Strings> load(Locale locale) async => Strings(locale);

  @override
  bool shouldReload(_Delegate old) => false;
}
