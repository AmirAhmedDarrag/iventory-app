/// The stored actions of the audit log in words.
const _words = <String, (String, String)>{
  'auth.signed_in': ('تسجيل دخول', 'Signed in'),
  'auth.failed': ('محاولة دخول فاشلة', 'Failed sign-in'),
  'user.owner_created': ('إنشاء حساب المالك', 'Owner account created'),
  'user.created': ('إضافة مستخدم', 'User added'),
  'user.password_reset': ('كلمة مرور جديدة لمستخدم', 'Password set for a user'),
  'user.password_recovered': ('استرجاع دخول المالك عن طريق المورّد', 'Owner sign-in recovered through the supplier'),
  'user.password_changed': ('تغيير كلمة المرور', 'Password changed'),
  'user.suspended': ('إيقاف مستخدم', 'User suspended'),
  'user.activated': ('إعادة تفعيل مستخدم', 'User reactivated'),
  'representative.created': ('إضافة مندوب', 'Representative added'),
  'representative.terms': ('تعديل شروط البيع لمندوب', 'Selling terms changed'),
  'backup.created': ('نسخة احتياطية', 'Backup made'),
  'backup.failed': ('فشل النسخ الاحتياطي', 'Backup failed'),
  'backup.folder_missing': ('مجلد النسخ غير موجود', 'Backup folder missing'),
  'device.pairing_requested': ('طلب اقتران هاتف', 'Phone asked to pair'),
  'device.pending': ('هاتف في الانتظار', 'Phone waiting'),
  'device.active': ('تفعيل هاتف', 'Phone approved'),
  'device.suspended': ('إيقاف هاتف مؤقتا', 'Phone suspended'),
  'device.revoked': ('إلغاء هاتف', 'Phone revoked'),
  'security.bad_device_signature': ('توقيع هاتف غير صحيح', 'Bad phone signature'),
  'security.bad_operation_signature': ('توقيع عملية غير صحيح', 'Bad record signature'),
  'security.tampered_duplicate': ('عملية مكررة بمحتوى مختلف', 'Altered duplicate record'),
  'sync.received': ('وصلت عملية من هاتف', 'Record received from a phone'),
  'product.created': ('إضافة منتج', 'Product added'),
  'product.updated': ('تعديل منتج', 'Product changed'),
  'product.archived': ('أرشفة منتج', 'Product archived'),
  'product.restored': ('استعادة منتج', 'Product restored'),
  'unit.created': ('إضافة وحدة', 'Unit added'),
  'category.created': ('إضافة تصنيف', 'Category added'),
  'brand.created': ('إضافة ماركة', 'Brand added'),
  'supplier.created': ('إضافة مورد', 'Supplier added'),
  'warehouse.created': ('إضافة مخزن', 'Warehouse added'),
  'customer.created': ('إضافة عميل', 'Customer added'),
  'customer.updated': ('تعديل عميل', 'Customer changed'),
  'customer.active': ('تفعيل عميل', 'Customer reactivated'),
  'customer.blocked': ('إيقاف التعامل مع عميل', 'Customer blocked'),
  'customer.archived': ('أرشفة عميل', 'Customer archived'),
  'customer.opening_balance': ('رصيد افتتاحي لعميل', 'Opening balance entered'),
  'stock.received': ('استلام من مورد', 'Goods received'),
  'stock.transfer': ('تحويل بين المخازن', 'Stock transferred'),
  'stock.reclassify': ('تغيير حالة بضاعة', 'Stock set aside'),
  'stock.write_off': ('إعدام بضاعة', 'Stock written off'),
  'stock.adjustment_requested': ('طلب تعديل مخزون', 'Stock change requested'),
  'stock.adjustment_rejected': ('رفض تعديل مخزون', 'Stock change rejected'),
  'count.opened': ('بدء جرد', 'Count started'),
  'count.submitted': ('تسليم جرد للاعتماد', 'Count submitted'),
  'count.posted': ('ترحيل جرد', 'Count posted'),
  'count.rejected': ('رفض جرد', 'Count rejected'),
  'count.cancelled': ('إلغاء جرد', 'Count cancelled'),
  'route.created': ('إضافة خط سير', 'Route added'),
  'route.updated': ('تعديل خط سير', 'Route changed'),
  'invoice.prepared': ('تجهيز فاتورة لعميل', 'Invoice prepared'),
  'invoice.prepared_changed': ('تعديل فاتورة مجهزة', 'Prepared invoice changed'),
  'invoice.prepared_cancelled': ('إلغاء فاتورة مجهزة', 'Prepared invoice cancelled'),
  'trip.created': ('إنشاء رحلة', 'Trip created'),
  'trip.planned': ('إعادة رحلة إلى التخطيط', 'Trip back to planned'),
  'trip.loading': ('بدء تحميل رحلة', 'Trip loading'),
  'trip.in_progress': ('خروج رحلة', 'Trip on the road'),
  'trip.returned': ('عودة رحلة', 'Trip returned'),
  'trip.closed': ('إغلاق رحلة', 'Trip closed'),
  'trip.cancelled': ('إلغاء رحلة', 'Trip cancelled'),
  'trip.stock_returned': ('رجوع بضاعة من رحلة', 'Trip goods returned'),
  'load.requested': ('طلب تحميل صنف', 'Load requested'),
  'load.handed_over': ('تسليم حمولة لمندوب', 'Load handed over'),
  'approval.approve': ('اعتماد عملية', 'Record approved'),
  'approval.reject': ('رفض عملية', 'Record rejected'),
  'approval.flag': ('تعليم عملية للتحقيق', 'Record flagged'),
  'approval.request_clarification': ('طلب توضيح', 'Clarification asked'),
  'approval.release': ('إعادة عملية للمراجعة', 'Record back to review'),
  'approval.conflict_resolved': ('حل تعارض', 'Conflict resolved'),
  'approval.exception_recover': ('استرداد بضاعة فاتورة مرفوضة', 'Rejected goods taken back'),
  'approval.exception_chargeRepresentative': ('تحميل بضاعة على مندوب', 'Goods charged to representative'),
  'approval.exception_writeOff': ('شطب بضاعة فاتورة مرفوضة', 'Rejected goods written off'),
  'finance.receipt': ('سند قبض', 'Receipt voucher'),
  'finance.payment': ('سند صرف', 'Payment voucher'),
  'finance.category': ('إضافة بند مصروفات', 'Expense category added'),
  'collection.reversed': ('إلغاء تحصيل', 'Collection reversed'),
  'expense.reversed': ('إلغاء مصروف', 'Expense reversed'),
  'invoice.sold': ('بيع من المكتب', 'Sold at the office'),
  'excel.imported': ('إدخال بيانات من Excel', 'Data entered from Excel'),
  'paper.changed': ('تغيير بيانات الفواتير', 'Invoice heading changed'),
  'invoice.reversed': ('إلغاء فاتورة', 'Invoice reversed'),
  'settlement.approved': ('اعتماد تسوية يومية', 'Settlement approved'),
};

/// Known actions in words, others as stored: an audit log hides nothing.
String auditWord(String action, bool arabic) {
  final word = _words[action];
  if (word != null) return arabic ? word.$1 : word.$2;
  if (action.startsWith('license.')) return arabic ? 'تغيير في الترخيص' : 'Licence changed';
  return '\u2066$action\u2069';
}

/// Stored actions whose words contain [text], for searching.
Iterable<String> auditActionsLike(String text) {
  final wanted = text.trim().toLowerCase();
  return [
    for (final MapEntry(key: action, value: (ar, en)) in _words.entries)
      if (ar.contains(wanted) || en.toLowerCase().contains(wanted)) action
  ];
}
