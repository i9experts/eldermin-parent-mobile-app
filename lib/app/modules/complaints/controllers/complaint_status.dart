import '../../../../core/design/design.dart';

/// What a parent sees for a case. The backend stores `open | in_process | closed`; "overdue" is an open / in-process case
/// whose `dueBy` has passed.
enum ComplaintStatus {
  open('Open', EmTone.info),
  inProgress('In progress', EmTone.warning),
  overdue('Overdue', EmTone.error),
  closed('Closed', EmTone.success);

  const ComplaintStatus(this.label, this.tone);
  final String label;
  final EmTone tone;
}

ComplaintStatus complaintStatusOf(Map<String, dynamic> c, DateTime now) {
  final status = c['status']?.toString();
  if (status == 'closed') return ComplaintStatus.closed;
  final due = DateTime.tryParse(c['dueBy']?.toString() ?? '');
  if (due != null && due.isBefore(now)) return ComplaintStatus.overdue;
  return status == 'in_process' ? ComplaintStatus.inProgress : ComplaintStatus.open;
}
