import 'dart:async';
import 'package:flutter/material.dart';
import '../models/shift.dart';
import '../models/shift_request.dart';
import '../services/shift_service.dart';
import '../services/firestore_service.dart';

enum ShiftApprovalState { idle, requesting, pending, approved, denied, unconfirmed }

class ShiftProvider extends ChangeNotifier {
  final ShiftService _shiftService;
  final FirestoreService _fs;

  Shift? _currentShift;
  ShiftRequest? _pendingRequest;
  String? _pendingRequestId;
  ShiftApprovalState _approvalState = ShiftApprovalState.idle;
  StreamSubscription<Shift?>? _shiftSub;
  StreamSubscription<ShiftRequest?>? _requestSub;

  ShiftProvider(this._shiftService, this._fs);

  Shift? get currentShift => _currentShift;
  ShiftRequest? get pendingRequest => _pendingRequest;
  ShiftApprovalState get approvalState => _approvalState;
  bool get hasOpenShift => _currentShift != null && _currentShift!.isOpen;

  void watchShift(String cashierUid) {
    _shiftSub?.cancel();
    _shiftSub = _fs.streamOpenShift(cashierUid).listen((shift) {
      _currentShift = shift;
      notifyListeners();
    });
  }

  Future<void> requestApproval({
    required String cashierUid,
    required String managerUid,
  }) async {
    _approvalState = ShiftApprovalState.requesting;
    notifyListeners();
    _pendingRequestId = await _shiftService.requestApproval(
      cashierUid: cashierUid,
      managerUid: managerUid,
    );
    _approvalState = ShiftApprovalState.pending;
    notifyListeners();

    _requestSub?.cancel();
    _requestSub = _shiftService.watchRequest(_pendingRequestId!).listen((req) {
      _pendingRequest = req;
      if (req?.status == 'approved') {
        _approvalState = ShiftApprovalState.approved;
      } else if (req?.status == 'denied') {
        _approvalState = ShiftApprovalState.denied;
      }
      notifyListeners();
    });
  }

  Future<String> openShift({
    required String cashierUid,
    required double startupCash,
    required bool confirmed,
  }) async {
    final managerUid = _pendingRequest?.managerUid;
    final id = await _shiftService.openShift(
      cashierUid: cashierUid,
      managerUid: managerUid,
      startupCash: startupCash,
      confirmed: confirmed,
    );
    _approvalState = confirmed ? ShiftApprovalState.approved : ShiftApprovalState.unconfirmed;
    _requestSub?.cancel();
    watchShift(cashierUid);
    notifyListeners();
    return id;
  }

  Future<void> closeCurrentShift() async {
    if (_currentShift == null) return;
    await _shiftService.closeShift(_currentShift!.id);
    _currentShift = null;
    _approvalState = ShiftApprovalState.idle;
    notifyListeners();
  }

  Future<void> approveRequest(String requestId) => _shiftService.approveRequest(requestId);
  Future<void> denyRequest(String requestId) => _shiftService.denyRequest(requestId);

  void reset() {
    _shiftSub?.cancel();
    _requestSub?.cancel();
    _currentShift = null;
    _pendingRequest = null;
    _pendingRequestId = null;
    _approvalState = ShiftApprovalState.idle;
    notifyListeners();
  }

  @override
  void dispose() {
    _shiftSub?.cancel();
    _requestSub?.cancel();
    super.dispose();
  }
}
