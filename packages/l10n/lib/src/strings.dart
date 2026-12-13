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
  String get comingLater => _('المنتجات والمخازن والعملاء تأتي في المرحلة التالية.', 'Products, warehouses and customers arrive in the next phase.');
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
