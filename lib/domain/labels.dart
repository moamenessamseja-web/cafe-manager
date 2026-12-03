/// Arabic names of the domain terms (used by reports and screens).
library;

import 'models.dart';

String txTypeLabel(TxType t) {
  switch (t) {
    case TxType.cashSale:
      return 'بيع نقدي';
    case TxType.creditSale:
      return 'بيع آجل';
    case TxType.customerCollection:
      return 'تحصيل من عميل';
    case TxType.supplierDelivery:
      return 'توريد من مورد (بالأجل)';
    case TxType.supplierPayment:
      return 'سداد لمورد';
    case TxType.advanceGiven:
      return 'سلفة لعامل';
    case TxType.advanceRepaid:
      return 'رد سلفة';
    case TxType.salaryPaid:
      return 'راتب مدفوع';
    case TxType.expense:
      return 'مصروف';
    case TxType.otherCashIn:
      return 'إيراد نقدي آخر';
    case TxType.otherCashOut:
      return 'مدفوعات أخرى';
  }
}

String shortageStatusLabel(ShortageStatus s) {
  switch (s) {
    case ShortageStatus.notDone:
      return 'لم يتم';
    case ShortageStatus.ordered:
      return 'تم الطلب';
    case ShortageStatus.bought:
      return 'تم الشراء';
  }
}

String attendanceLabel(AttendanceStatus s) => s == AttendanceStatus.present ? 'حاضر' : 'غائب';
