import '../models/shift.dart';
import '../models/shift_request.dart';
import 'firestore_service.dart';

class ShiftService {
  final FirestoreService _fs;
  ShiftService(this._fs);

  Future<String> requestApproval({
    required String cashierUid,
    required String managerUid,
  }) =>
      _fs.createShiftRequest(cashierUid: cashierUid, managerUid: managerUid);

  Stream<ShiftRequest?> watchRequest(String requestId) =>
      _fs.streamShiftRequest(requestId);

  Future<String> openShift({
    required String cashierUid,
    String? managerUid,
    required double startupCash,
    required bool confirmed,
  }) {
    final shift = Shift(
      id: '',
      cashierUid: cashierUid,
      managerUid: managerUid,
      startupCash: startupCash,
      status: confirmed ? 'open' : 'opened_unconfirmed',
      openedAt: DateTime.now(),
    );
    return _fs.createShift(shift);
  }

  Future<void> closeShift(String shiftId) => _fs.closeShift(shiftId);

  Future<void> approveRequest(String requestId) =>
      _fs.respondToShiftRequest(requestId, 'approved');

  Future<void> denyRequest(String requestId) =>
      _fs.respondToShiftRequest(requestId, 'denied');
}
