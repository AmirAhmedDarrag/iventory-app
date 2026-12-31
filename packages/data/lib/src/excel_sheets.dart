import 'package:khazanti_domain/khazanti_domain.dart';

import 'workbook.dart';

/// A word in both languages of the product.
typedef Words = ({String ar, String en});

extension Pick on Words {
  String of(bool arabic) => arabic ? ar : en;
}

Words w(String ar, String en) => (ar: ar, en: en);

/// One column of the example workbook.
class ExcelColumn {
  const ExcelColumn(this.key, this.ar, this.en,
      {this.required = false, this.look = Look.text, this.options = const [], this.hintAr = '', this.hintEn = '', this.width = 16, this.older});
  final String key, ar, en, hintAr, hintEn;
  final bool required;
  final Look look;
  final double width;

  /// What files made for an earlier version call it.
  final String? older;

  /// What may be written: its code, then the words for it.
  final List<(String, String, String)> options;

  String heading(bool arabic) => (arabic ? ar : en) + (required ? ' *' : '');
}

const _yesNo = [('1', 'نعم', 'Yes'), ('0', 'لا', 'No')];
const _methods = [('cash', 'نقدي', 'Cash'), ('bank_transfer', 'تحويل بنكي', 'Bank transfer'),
  ('wallet', 'محفظة إلكترونية', 'E-wallet'),
  ('instapay', 'إنستا باي', 'InstaPay')];
const _buckets = [
  ('sellable', 'صالح للبيع', 'Sellable'),
  ('damaged', 'تالف', 'Damaged'),
  ('expired', 'منتهي الصلاحية', 'Expired'),
  ('quarantine', 'محتجز للفحص', 'Quarantine'),
];

const _sku = ExcelColumn('sku', 'كود المنتج', 'SKU',
    required: true, hintAr: 'كما كُتب في ورقة المنتجات، أو كود منتج مسجل.', hintEn: 'As in the Products sheet, or one already recorded.');
const _unit = ExcelColumn('unit', 'الوحدة', 'Unit',
    hintAr: 'اتركها فارغة للوحدة الأساسية.', hintEn: 'Empty means the base unit.');
const _quantity = ExcelColumn('quantity', 'الكمية', 'Quantity', required: true, look: Look.plain, width: 11);
const _warehouse = ExcelColumn('warehouse', 'المخزن', 'Warehouse',
    hintAr: 'اسم المخزن أو كوده. اتركه فارغًا إن كان لديك مخزن واحد.',
    hintEn: 'Its name or code. Leave it empty when there is only one.');
const _customer = ExcelColumn('customer', 'العميل', 'Customer',
    required: true, hintAr: 'اسم العميل أو كوده.', hintEn: 'Name or code.', width: 22);
const _price = ExcelColumn('price', 'السعر', 'Price',
    look: Look.money, hintAr: 'اتركه فارغًا ليؤخذ السعر المسجل.', hintEn: 'Empty takes the recorded price.', width: 11);
const _discount = ExcelColumn('discount', 'الخصم بالجنيه', 'Discount amount',
    look: Look.money, hintAr: 'خصم على السطر كله.', hintEn: 'Off the whole line.', width: 14);

/// Everything that can be entered from Excel, in the order it is entered:
/// each may use what those before it brought.
enum ExcelSheet {
  warehouses('المخازن', 'Warehouses', 'أماكن التخزين عندك.', 'Where you keep goods.', Permission.inventoryManage, [
    ExcelColumn('code', 'كود المخزن', 'Warehouse code', required: true),
    ExcelColumn('name', 'اسم المخزن', 'Warehouse name', required: true, width: 24),
    ExcelColumn('address', 'العنوان', 'Address', width: 30),
  ]),
  suppliers('الموردون', 'Suppliers', 'من تشتري منهم. يُسجلون عملاء مثل غيرهم.', 'Whom you buy from; they are recorded as customers.', Permission.purchasesManage, [
    ExcelColumn('name', 'اسم المورد', 'Supplier name', required: true, width: 24),
    ExcelColumn('phone', 'الهاتف', 'Phone'),
  ]),
  products(
      'المنتجات',
      'Products',
      'كل منتج في صف. إن كان يُباع بأكثر من وحدة فأضف صفًا لكل وحدة بنفس الكود.',
      'One row a product. One sold in several units has a row for each, with the same SKU.',
      Permission.catalogManage, [
    ExcelColumn('sku', 'كود المنتج', 'SKU',
        required: true,
        hintAr: 'رقم أو رمز لا يتكرر. إن كان مسجلًا من قبل فستُعدل بياناته.',
        hintEn: 'A code of its own. One already recorded is updated.'),
    ExcelColumn('name', 'اسم المنتج', 'Product name', hintAr: 'مطلوب للمنتج الجديد.', hintEn: 'Required for a new product.', width: 28),
    ExcelColumn('nameEn', 'الاسم بالإنجليزية', 'English name', width: 20),
    ExcelColumn('category', 'التصنيف', 'Category', hintAr: 'يُضاف التصنيف إن لم يكن مسجلًا.', hintEn: 'Added when it is new.'),
    ExcelColumn('brand', 'الماركة', 'Brand', hintAr: 'تُضاف الماركة إن لم تكن مسجلة.', hintEn: 'Added when it is new.'),
    ExcelColumn('tax', 'الضريبة %', 'Tax %', look: Look.plain, hintAr: 'مثل 14. فارغة تعني بلا ضريبة.', hintEn: 'Such as 14. Empty is none.', width: 11),
    ExcelColumn('minStock', 'الحد الأدنى للمخزون', 'Minimum stock',
        look: Look.plain, hintAr: 'بالوحدة الأساسية. ينبهك البرنامج عند الوصول إليه.', hintEn: 'In base units; you are told when it is reached.', width: 18),
    ExcelColumn('expiry', 'له تاريخ صلاحية', 'Has expiry', options: _yesNo, width: 15),
    ExcelColumn('unit', 'الوحدة', 'Unit', hintAr: 'قطعة، علبة، كرتونة… تُضاف إن لم تكن مسجلة.', hintEn: 'Piece, box, carton… added when it is new.'),
    ExcelColumn('factor', 'عدد القطع في الوحدة', 'Pieces in unit',
        look: Look.plain, hintAr: 'الوحدة الأساسية 1. كرتونة بها 12 قطعة اكتب 12.', hintEn: '1 for the base unit, 12 for a carton of 12.', width: 18),
    ExcelColumn('barcode', 'الباركود', 'Barcode', width: 18),
    ExcelColumn('sale', 'سعر البيع', 'Sale price', look: Look.money, hintAr: 'سعر هذه الوحدة.', hintEn: 'Of this unit.', width: 12),
    ExcelColumn('minimum', 'أقل سعر بيع', 'Minimum price', look: Look.money, width: 14),
  ]),
  stock('رصيد واستلام بضاعة', 'Stock received', 'رصيد أول المدة، أو بضاعة اشتريتها.',
      'Opening stock, or goods you bought.', Permission.purchasesManage, [
    _warehouse,
    ExcelColumn('supplier', 'اشتريتها من', 'Bought from',
        older: 'المورد',
        hintAr: 'اسم أو كود العميل الذي اشتريت منه. اتركه فارغًا لرصيد أول المدة. يُضاف إن لم يكن مسجلًا.', hintEn: 'The customer you bought from. Empty for opening stock. Added when new.', width: 20),
    _sku,
    _unit,
    _quantity,
    ExcelColumn('cost', 'تكلفة الوحدة', 'Unit cost', required: true, look: Look.money, hintAr: 'سعر شراء الوحدة المكتوبة في الصف.', hintEn: 'What the unit in this row was bought for.', width: 14),
    ExcelColumn('batch', 'رقم التشغيلة', 'Batch', hintAr: 'مطلوب للأصناف التي لها تاريخ صلاحية.', hintEn: 'Required for goods that expire.'),
    ExcelColumn('expiry', 'تاريخ الصلاحية', 'Expiry date', look: Look.date, hintAr: 'سنة-شهر-يوم مثل 2027-06-30', hintEn: 'Year-month-day, such as 2027-06-30', width: 16),
  ]),
  users('مستخدمو المكتب', 'Office users', 'من يعمل على برنامج الكمبيوتر.', 'Who works on the computer.', Permission.usersManage, [
    ExcelColumn('name', 'الاسم', 'Name', required: true, width: 22),
    ExcelColumn('username', 'اسم المستخدم', 'Username', required: true),
    ExcelColumn('password', 'كلمة المرور', 'Password', required: true, hintAr: '8 حروف أو أكثر. احذف الملف بعد الإدخال.', hintEn: '8 letters or more. Delete the file afterwards.'),
    ExcelColumn('role', 'الوظيفة', 'Role', required: true, options: [
      ('manager', 'مدير', 'Manager'),
      ('accountant', 'محاسب', 'Accountant'),
      ('storekeeper', 'أمين مخزن', 'Storekeeper'),
      ('seller', 'بائع', 'Seller'),
    ]),
  ]),
  representatives('المندوبون', 'Representatives', 'من يبيع بالهاتف عند العملاء.', 'Who sells from the phone.', Permission.usersManage, [
    ExcelColumn('code', 'كود المندوب', 'Representative code', required: true, hintAr: 'حروف إنجليزية وأرقام، حتى 8.', hintEn: 'Up to 8 English letters and digits.', width: 18),
    ExcelColumn('name', 'الاسم', 'Name', hintAr: 'مطلوب للمندوب الجديد.', hintEn: 'Required for a new one.', width: 22),
    ExcelColumn('username', 'اسم المستخدم', 'Username', hintAr: 'مطلوب للمندوب الجديد.', hintEn: 'Required for a new one.'),
    ExcelColumn('password', 'كلمة المرور', 'Password', hintAr: '8 حروف أو أكثر. مطلوبة للمندوب الجديد.', hintEn: '8 letters or more. Required for a new one.'),
    _warehouse,
    ExcelColumn('discount', 'أقصى خصم %', 'Maximum discount %', look: Look.plain, width: 14),
    ExcelColumn('override', 'يغير السعر', 'May change price', options: _yesNo, width: 12),
    ExcelColumn('credit', 'يبيع آجل', 'May sell on credit', options: _yesNo, width: 12),
    ExcelColumn('salesTarget', 'هدف البيع الشهري', 'Monthly sales target', look: Look.money),
    ExcelColumn('collectionTarget', 'هدف التحصيل الشهري', 'Monthly collection target', look: Look.money, width: 18),
  ]),
  customers('العملاء', 'Customers', 'المحلات والعملاء، وما عليهم من قبل.', 'Shops and customers, and what they already owe.',
      Permission.customersManage, [
    ExcelColumn('code', 'كود العميل', 'Customer code', hintAr: 'اتركه فارغًا ليعطيه البرنامج كودًا.', hintEn: 'Leave it empty and one is given.'),
    ExcelColumn('name', 'اسم العميل', 'Customer name', hintAr: 'مطلوب للعميل الجديد.', hintEn: 'Required for a new one.', width: 24),
    ExcelColumn('category', 'النوع', 'Type', hintAr: 'بقالة، سوبر ماركت، صيدلية…', hintEn: 'Grocery, supermarket, pharmacy…'),
    ExcelColumn('phone', 'الهاتف', 'Phone'),
    ExcelColumn('phone2', 'هاتف آخر', 'Other phone'),
    ExcelColumn('address', 'العنوان', 'Address', width: 30),
    ExcelColumn('latitude', 'خط العرض', 'Latitude', look: Look.plain, width: 12),
    ExcelColumn('longitude', 'خط الطول', 'Longitude', look: Look.plain, width: 12),
    ExcelColumn('representative', 'المندوب', 'Representative', hintAr: 'كود المندوب أو اسمه.', hintEn: 'Code or name.'),
    ExcelColumn('credit', 'حد الائتمان', 'Credit limit', look: Look.money, hintAr: 'أقصى ما يُسمح أن يكون عليه.', hintEn: 'The most they may owe.', width: 14),
    ExcelColumn('opening', 'رصيد أول المدة', 'Opening balance', look: Look.money, hintAr: 'ما عليه قبل البرنامج. يُسجل مرة واحدة.', hintEn: 'Owed before this system. Recorded once.', width: 16),
  ]),
  routes('خطوط السير', 'Routes', 'كل عميل على الخط في صف.', 'A row for each customer on the route.', Permission.tripsManage, [
    ExcelColumn('route', 'خط السير', 'Route', required: true, width: 22),
    _customer,
    ExcelColumn('order', 'الترتيب', 'Order', look: Look.plain, hintAr: 'ترتيب الزيارة. فارغ يعني ترتيب الصفوف.', hintEn: 'Order of the visit. Empty keeps the rows\' order.', width: 10),
  ]),
  trips('الرحلات', 'Trips', 'كل رحلة في صف.', 'One row a trip.', Permission.tripsManage, [
    ExcelColumn('ref', 'رقم الرحلة عندك', 'Your trip number', required: true, hintAr: 'أي رقم أو كلمة، لتكتبه في ورقتي التحميل والفواتير.', hintEn: 'Any number or word, to use in the sheets for loads and invoices.', width: 18),
    ExcelColumn('representative', 'المندوب', 'Representative', required: true, hintAr: 'كود المندوب أو اسمه.', hintEn: 'Code or name.'),
    _warehouse,
    ExcelColumn('date', 'التاريخ', 'Date', required: true, look: Look.date, hintAr: 'سنة-شهر-يوم', hintEn: 'Year-month-day', width: 14),
    ExcelColumn('route', 'خط السير', 'Route', width: 22),
  ]),
  loads('تحميل الرحلات', 'Trip loads', 'البضاعة المطلوب تحميلها مع المندوب.', 'Goods to load for the representative.',
      Permission.tripsManage, [
    ExcelColumn('trip', 'الرحلة', 'Trip', required: true, hintAr: 'رقمك في ورقة الرحلات، أو رقم رحلة مسجلة مثل TRP-000001', hintEn: 'Your number in the Trips sheet, or a recorded one such as TRP-000001', width: 18),
    _sku,
    _unit,
    _quantity,
  ]),
  prepared('فواتير الرحلات', 'Trip invoices', 'فواتير جاهزة يسلمها المندوب. كل صنف في صف.', 'Invoices for the representative to deliver. One row an item.',
      Permission.tripsManage, [
    ExcelColumn('ref', 'رقم الفاتورة عندك', 'Your invoice number', required: true, hintAr: 'كرره لكل أصناف الفاتورة. البرنامج يعطيها رقمًا رسميًا.', hintEn: 'The same for all its items. An official number is given.', width: 18),
    ExcelColumn('trip', 'الرحلة', 'Trip', required: true, width: 18),
    _customer,
    _sku,
    _unit,
    _quantity,
    _price,
    _discount,
    ExcelColumn('note', 'ملاحظة', 'Note', width: 24),
  ]),
  sales('فواتير البيع', 'Sales invoices', 'بيع من المكتب مباشرة بتاريخ اليوم. كل صنف في صف.', 'Sales from the office, dated today. One row an item.',
      Permission.salesManage, [
    ExcelColumn('ref', 'رقم الفاتورة عندك', 'Your invoice number', required: true, hintAr: 'كرره لكل أصناف الفاتورة. البرنامج يعطيها رقمًا رسميًا.', hintEn: 'The same for all its items. An official number is given.', width: 18),
    _warehouse,
    _customer,
    _sku,
    _unit,
    _quantity,
    _price,
    _discount,
    ExcelColumn('paid', 'المدفوع', 'Paid', look: Look.plain, hintAr: 'المبلغ، أو كلمة «كامل». فارغ يعني آجل بالكامل.', hintEn: 'An amount, or the word full. Empty is all on account.', width: 12),
    ExcelColumn('method', 'طريقة الدفع', 'Method', options: _methods),
    ExcelColumn('reference', 'رقم التحويل', 'Transfer number'),
  ]),
  receipts('سندات القبض', 'Receipts', 'مبالغ دفعها العملاء في المكتب أو البنك.', 'Money customers paid at the office or into the bank.',
      Permission.financeManage, [
    _customer,
    ExcelColumn('amount', 'المبلغ', 'Amount', required: true, look: Look.money, width: 12),
    ExcelColumn('method', 'الطريقة', 'Method', options: _methods),
    ExcelColumn('reference', 'رقم التحويل', 'Transfer number', hintAr: 'مطلوب للتحويل البنكي.', hintEn: 'Required for a bank transfer.'),
  ]),
  payments('سندات الصرف', 'Payments', 'مصروفات من خزنة المكتب.', 'Expenses out of the main cashbox.', Permission.financeManage, [
    ExcelColumn('category', 'بند الصرف', 'Expense type', required: true, hintAr: 'إيجار، وقود… يُضاف إن لم يكن مسجلًا.', hintEn: 'Rent, fuel… added when it is new.', width: 20),
    ExcelColumn('amount', 'المبلغ', 'Amount', required: true, look: Look.money, width: 12),
    ExcelColumn('note', 'ملاحظة', 'Note', width: 28),
  ]),
  adjustments('حركات المخزون', 'Stock adjustments', 'تحويل بين المخازن، أو عزل تالف، أو إعدام.', 'Transfers, goods set aside, and write-offs.',
      Permission.inventoryManage, [
    ExcelColumn('kind', 'الحركة', 'Kind', required: true, options: [
      ('transfer', 'تحويل', 'Transfer'),
      ('reclassify', 'تغيير الحالة', 'Change state'),
      ('write_off', 'إعدام', 'Write off'),
    ]),
    _warehouse,
    _sku,
    _unit,
    _quantity,
    ExcelColumn('to', 'إلى مخزن', 'To warehouse', hintAr: 'للتحويل فقط.', hintEn: 'For a transfer only.'),
    ExcelColumn('from_state', 'الحالة الآن', 'Present state', options: _buckets, hintAr: 'فارغة تعني صالح للبيع.', hintEn: 'Empty is sellable.'),
    ExcelColumn('to_state', 'الحالة الجديدة', 'New state', options: _buckets, hintAr: 'لتغيير الحالة فقط.', hintEn: 'For a change of state only.'),
    ExcelColumn('batch', 'رقم التشغيلة', 'Batch', hintAr: 'مطلوب إن كان للصنف أكثر من تشغيلة.', hintEn: 'Required when there is more than one.'),
    ExcelColumn('reason', 'السبب', 'Reason', hintAr: 'مطلوب لتغيير الحالة والإعدام.', hintEn: 'Required except for a transfer.', width: 24),
  ]),
  count('الجرد', 'Stock count', 'ما عددته فعلًا. الصنف الذي لا تكتبه يبقى كما هو.', 'What was counted. Goods not written stay as they are.',
      Permission.inventoryManage, [
    _warehouse,
    _sku,
    ExcelColumn('batch', 'رقم التشغيلة', 'Batch', hintAr: 'مطلوب إن كان للصنف أكثر من تشغيلة.', hintEn: 'Required when there is more than one.'),
    _unit,
    ExcelColumn('quantity', 'العدد الفعلي', 'Counted', required: true, look: Look.plain, width: 12),
  ]);

  const ExcelSheet(this.ar, this.en, this.aboutAr, this.aboutEn, this.permission, this.columns);
  final String ar, en, aboutAr, aboutEn;
  final Permission permission;
  final List<ExcelColumn> columns;

  String label(bool arabic) => arabic ? ar : en;
}

/// Rows that show how each sheet is filled. They agree with each other, so the
/// examples could be entered as they are.
List<Map<String, Object>> excelExamples(ExcelSheet sheet, bool arabic) {
  String t(String ar, String en) => arabic ? ar : en;
  final main = t('المخزن الرئيسي', 'Main warehouse'), shop = t('بقالة النور', 'Al Nour Grocery');
  final piece = t('قطعة', 'Piece'), carton = t('كرتونة', 'Carton'), yes = t('نعم', 'Yes'), no = t('لا', 'No');
  final route = t('وسط البلد', 'Downtown');
  final day = DateTime.utc(2027, 1, 15);
  return switch (sheet) {
    ExcelSheet.warehouses => [
        {'code': 'MAIN', 'name': main, 'address': t('12 شارع الجمهورية', '12 Republic Street')},
        {'code': 'B2', 'name': t('مخزن الفرع', 'Branch warehouse')},
      ],
    ExcelSheet.suppliers => [
        {'name': t('شركة الوادي', 'El Wadi Company'), 'phone': '01000000001'},
      ],
    ExcelSheet.products => [
        {
          'sku': 'TEA250', 'name': t('شاي 250 جم', 'Tea 250 g'), 'category': t('مشروبات', 'Drinks'), 'tax': 14, //
          'minStock': 48, 'expiry': no, 'unit': piece, 'factor': 1, 'barcode': '6220000000017', 'sale': 32.5, 'minimum': 30,
        },
        {'sku': 'TEA250', 'unit': carton, 'factor': 12, 'barcode': '6220000000024', 'sale': 375, 'minimum': 350},
        {
          'sku': 'MILK1', 'name': t('لبن 1 لتر', 'Milk 1 l'), 'category': t('ألبان', 'Dairy'), 'expiry': yes, //
          'unit': piece, 'factor': 1, 'barcode': '6220000000031', 'sale': 42,
        },
      ],
    ExcelSheet.stock => [
        {'warehouse': main, 'sku': 'TEA250', 'unit': carton, 'quantity': 40, 'cost': 300},
        {
          'warehouse': main, 'supplier': t('شركة الوادي', 'El Wadi Company'), 'sku': 'MILK1', 'unit': piece, //
          'quantity': 100, 'cost': 34, 'batch': 'L-501', 'expiry': DateTime.utc(2027, 6, 30),
        },
      ],
    ExcelSheet.users => [
        {'name': t('منى علي', 'Mona Ali'), 'username': 'mona', 'password': 'change-me-1', 'role': t('محاسب', 'Accountant')},
      ],
    ExcelSheet.representatives => [
        {
          'code': 'R1', 'name': t('محمود سعيد', 'Mahmoud Said'), 'username': 'mahmoud', 'password': 'change-me-2', //
          'warehouse': main, 'discount': 5, 'override': no, 'credit': yes, 'salesTarget': 100000, 'collectionTarget': 80000,
        },
      ],
    ExcelSheet.customers => [
        {
          'code': 'C-101', 'name': shop, 'category': t('بقالة', 'Grocery'), 'phone': '01000000002', //
          'address': t('5 شارع النيل', '5 Nile Street'), 'representative': 'R1', 'credit': 5000, 'opening': 750,
        },
        {'name': t('ماركت السلام', 'Al Salam Market'), 'phone': '01000000003', 'representative': 'R1', 'credit': 10000},
      ],
    ExcelSheet.routes => [
        {'route': route, 'customer': shop, 'order': 1},
        {'route': route, 'customer': t('ماركت السلام', 'Al Salam Market'), 'order': 2},
      ],
    ExcelSheet.trips => [
        {'ref': '1', 'representative': 'R1', 'warehouse': main, 'date': day, 'route': route},
      ],
    ExcelSheet.loads => [
        {'trip': '1', 'sku': 'TEA250', 'unit': carton, 'quantity': 5},
        {'trip': '1', 'sku': 'MILK1', 'quantity': 24},
      ],
    ExcelSheet.prepared => [
        {'ref': 'A', 'trip': '1', 'customer': shop, 'sku': 'TEA250', 'unit': carton, 'quantity': 2},
        {'ref': 'A', 'trip': '1', 'customer': shop, 'sku': 'MILK1', 'quantity': 6, 'discount': 10},
      ],
    ExcelSheet.sales => [
        {
          'ref': 'B', 'warehouse': main, 'customer': shop, 'sku': 'TEA250', 'unit': piece, 'quantity': 10, //
          'paid': t('كامل', 'full'), 'method': t('نقدي', 'Cash'),
        },
      ],
    ExcelSheet.receipts => [
        {'customer': shop, 'amount': 250, 'method': t('نقدي', 'Cash')},
      ],
    ExcelSheet.payments => [
        {'category': t('وقود', 'Fuel'), 'amount': 100, 'note': t('سيارة التوزيع', 'Delivery van')},
      ],
    ExcelSheet.adjustments => [
        {'kind': t('تحويل', 'Transfer'), 'warehouse': main, 'sku': 'TEA250', 'unit': carton, 'quantity': 3, 'to': 'B2'},
        {
          'kind': t('تغيير الحالة', 'Change state'), 'warehouse': main, 'sku': 'MILK1', 'quantity': 2, //
          'to_state': t('تالف', 'Damaged'), 'batch': 'L-501', 'reason': t('كرتونة مكسورة', 'Broken carton'),
        },
      ],
    ExcelSheet.count => [
        {'warehouse': main, 'sku': 'MILK1', 'batch': 'L-501', 'quantity': 97},
      ],
  };
}
