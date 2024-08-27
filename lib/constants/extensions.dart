import 'package:intl/intl.dart';

extension StringToDateTimeFormatting on String {
  String toFormattedDateTime() {
    try {
      DateTime dateTime = DateTime.parse(this);
      final DateFormat formatter = DateFormat('EEEE, MMM d, yyyy h:mm a');
      return formatter.format(dateTime);
    } catch (e) {
      return 'Invalid Date';
    }
  }

  String toFormattedDate() {
    try {
      DateTime dateTime = DateTime.parse(this);
      final DateFormat formatter = DateFormat('EEEE, MMM d, yyyy');
      return formatter.format(dateTime);
    } catch (e) {
      return 'Invalid Date';
    }
  }
}
