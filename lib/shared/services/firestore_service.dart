import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:uuid/uuid.dart';
import '../models/employee.dart';
import '../models/product.dart';
import '../models/raw_ingredient.dart';
import '../models/recipe_item.dart';
import '../models/finished_stock.dart';
import '../models/shift.dart';
import '../models/shift_request.dart';
import '../models/transaction.dart';
import '../models/transaction_item.dart';
import '../models/stock_ledger_entry.dart';

class FirestoreService {
  final _db = FirebaseFirestore.instance;
  final _uuid = const Uuid();

  // Employees
  Stream<List<Employee>> streamEmployees({String? role, bool activeOnly = true}) {
    Query q = _db.collection('employees').where('active', isEqualTo: activeOnly);
    if (role != null) q = q.where('role', isEqualTo: role);
    return q.snapshots().map(
          (s) => s.docs.map(Employee.fromFirestore).toList(),
        );
  }

  Future<Employee?> getEmployee(String uid) async {
    final doc = await _db.collection('employees').doc(uid).get();
    return doc.exists ? Employee.fromFirestore(doc) : null;
  }

  Future<void> updateEmployee(String uid, Map<String, dynamic> data) =>
      _db.collection('employees').doc(uid).update(data);

  Future<void> updateFcmToken(String uid, String token) =>
      _db.collection('employees').doc(uid).update({'fcmToken': token});

  // Products
  Stream<List<Product>> streamProducts({bool archivedOnly = false}) => _db
      .collection('products')
      .where('active', isEqualTo: true)
      .snapshots()
      .map((s) => s.docs
          .map(Product.fromFirestore)
          .where((p) => archivedOnly ? p.archived : !p.archived)
          .toList());

  Future<String> createProduct(Product product) async {
    final docRef = _db.collection('products').doc();
    await docRef.set(product.toFirestore());
    return docRef.id;
  }

  Future<void> updateProduct(String id, Map<String, dynamic> data) =>
      _db.collection('products').doc(id).update(data);

  Future<void> archiveProduct(String id) =>
      _db.collection('products').doc(id).update({'archived': true});

  Future<void> restoreProduct(String id) =>
      _db.collection('products').doc(id).update({'archived': false});

  // Recipe (subcollection under each product)
  Stream<List<RecipeItem>> streamProductRecipe(String productId) =>
      _db
          .collection('products')
          .doc(productId)
          .collection('recipe')
          .snapshots()
          .map((s) => s.docs.map(RecipeItem.fromFirestore).toList());

  /// Replaces the entire recipe for a product with the new list.
  Future<void> saveProductRecipe(String productId, List<RecipeItem> items) async {
    final col = _db.collection('products').doc(productId).collection('recipe');
    // Delete existing recipe items
    final existing = await col.get();
    final batch = _db.batch();
    for (final doc in existing.docs) {
      batch.delete(doc.reference);
    }
    // Write new items
    for (final item in items) {
      batch.set(col.doc(), item.toFirestore());
    }
    await batch.commit();
  }

  // Raw Ingredients
  Stream<List<RawIngredient>> streamRawIngredients({bool archivedOnly = false}) => _db
      .collection('raw_ingredients')
      .snapshots()
      .map((s) => s.docs
          .map(RawIngredient.fromFirestore)
          .where((i) => archivedOnly ? i.archived : !i.archived)
          .toList());

  Future<void> createRawIngredient(RawIngredient ingredient) async {
    final docRef = _db.collection('raw_ingredients').doc();
    await docRef.set(ingredient.toFirestore());
  }

  Future<void> updateRawIngredient(String id, Map<String, dynamic> data) =>
      _db.collection('raw_ingredients').doc(id).update(data);

  Future<void> archiveRawIngredient(String id) =>
      _db.collection('raw_ingredients').doc(id).update({'archived': true});

  Future<void> restoreRawIngredient(String id) =>
      _db.collection('raw_ingredients').doc(id).update({'archived': false});

  // Finished Stock
  Stream<List<FinishedStock>> streamFinishedStock() => _db
      .collection('finished_stock')
      .snapshots()
      .map((s) => s.docs.map(FinishedStock.fromFirestore).toList());

  Future<FinishedStock?> getFinishedStock(String productId) async {
    final doc = await _db.collection('finished_stock').doc(productId).get();
    return doc.exists ? FinishedStock.fromFirestore(doc) : null;
  }

  // Shifts
  Stream<Shift?> streamOpenShift(String cashierUid) => _db
      .collection('shifts')
      .where('cashierUid', isEqualTo: cashierUid)
      .where('status', whereIn: ['open', 'opened_unconfirmed'])
      .limit(1)
      .snapshots()
      .map((s) => s.docs.isEmpty ? null : Shift.fromFirestore(s.docs.first));

  Stream<List<Shift>> streamAllShifts() => _db
      .collection('shifts')
      .orderBy('openedAt', descending: true)
      .limit(50)
      .snapshots()
      .map((s) => s.docs.map(Shift.fromFirestore).toList());

  Future<String> createShift(Shift shift) async {
    final id = _uuid.v4();
    await _db.collection('shifts').doc(id).set(shift.toFirestore());
    return id;
  }

  Future<void> approveShift(String shiftId) => _db
      .collection('shifts')
      .doc(shiftId)
      .update({'status': 'open'});

  Future<void> closeShift(String shiftId) => _db
      .collection('shifts')
      .doc(shiftId)
      .update({'status': 'closed', 'closedAt': Timestamp.now()});

  // Shift Requests
  Future<String> createShiftRequest({
    required String cashierUid,
    required String managerUid,
  }) async {
    final id = _uuid.v4();
    await _db.collection('shiftRequests').doc(id).set({
      'cashierUid': cashierUid,
      'managerUid': managerUid,
      'status': 'pending',
      'requestedAt': Timestamp.now(),
    });
    return id;
  }

  Stream<ShiftRequest?> streamShiftRequest(String id) => _db
      .collection('shiftRequests')
      .doc(id)
      .snapshots()
      .map((d) => d.exists ? ShiftRequest.fromFirestore(d) : null);

  Stream<List<ShiftRequest>> streamPendingRequestsForManager(String managerUid) =>
      _db
          .collection('shiftRequests')
          .where('managerUid', isEqualTo: managerUid)
          .where('status', isEqualTo: 'pending')
          .snapshots()
          .map((s) => s.docs.map(ShiftRequest.fromFirestore).toList());

  Future<void> respondToShiftRequest(String id, String status) =>
      _db.collection('shiftRequests').doc(id).update({
        'status': status,
        'respondedAt': Timestamp.now(),
      });

  Stream<List<ShiftRequest>> streamApprovalHistory(String managerUid) => _db
      .collection('shiftRequests')
      .where('managerUid', isEqualTo: managerUid)
      .orderBy('requestedAt', descending: true)
      .limit(30)
      .snapshots()
      .map((s) => s.docs.map(ShiftRequest.fromFirestore).toList());

  // Transactions
  Future<String> completeSale({
    required String employeeId,
    required String shiftId,
    required double totalAmount,
    required String paymentMethod,
    required List<Map<String, dynamic>> items,
  }) async {
    final txId = _uuid.v4();
    final now = DateTime.now();
    final batch = _db.batch();

    // Transaction doc
    batch.set(_db.collection('transactions').doc(txId), {
      'employee_id': employeeId,
      'shift_id': shiftId,
      'trans_date': Timestamp.fromDate(now),
      'trans_time': '${now.hour.toString().padLeft(2, '0')}:${now.minute.toString().padLeft(2, '0')}',
      'total_amount': totalAmount,
      'payment_method': paymentMethod,
    });

    // Transaction items + finished_stock deduction
    for (final item in items) {
      final itemId = _uuid.v4();
      batch.set(_db.collection('transaction_items').doc(itemId), {
        'transaction_id': txId,
        'product_id': item['productId'],
        'product_name': item['productName'],
        'quantity': item['quantity'],
        'unit_price': item['unitPrice'],
        'subtotal': item['subtotal'],
      });

      batch.update(
        _db.collection('finished_stock').doc(item['productId']),
        {'current_qty': FieldValue.increment(-(item['quantity'] as int))},
      );

      final ledgerId = _uuid.v4();
      batch.set(_db.collection('stock_ledger').doc(ledgerId), {
        'ref_id': txId,
        'product_id': item['productId'],
        'qty_change': -(item['quantity'] as int).toDouble(),
        'type': 'sale_deduction',
        'created_at': Timestamp.now(),
        'encoded_by': employeeId,
      });
    }

    await batch.commit();
    return txId;
  }

  Stream<List<Transaction_>> streamTodayTransactions() {
    final startOfDay = DateTime.now().copyWith(hour: 0, minute: 0, second: 0, millisecond: 0);
    return _db
        .collection('transactions')
        .where('trans_date', isGreaterThanOrEqualTo: Timestamp.fromDate(startOfDay))
        .snapshots()
        .map((s) => s.docs.map(Transaction_.fromFirestore).toList());
  }

  Stream<List<Transaction_>> streamTransactionsForDate(DateTime date) {
    final start = date.copyWith(hour: 0, minute: 0, second: 0, millisecond: 0);
    final end = date.copyWith(hour: 23, minute: 59, second: 59);
    return _db
        .collection('transactions')
        .where('trans_date', isGreaterThanOrEqualTo: Timestamp.fromDate(start))
        .where('trans_date', isLessThanOrEqualTo: Timestamp.fromDate(end))
        .snapshots()
        .map((s) => s.docs.map(Transaction_.fromFirestore).toList());
  }

  Future<List<TransactionItem>> getItemsForTransaction(String txId) async {
    final snap = await _db
        .collection('transaction_items')
        .where('transaction_id', isEqualTo: txId)
        .get();
    return snap.docs.map(TransactionItem.fromFirestore).toList();
  }

  /// Fetch all transaction items for a list of transaction IDs
  Future<List<TransactionItem>> getItemsForTransactions(List<String> txIds) async {
    if (txIds.isEmpty) return [];
    // Firestore whereIn supports up to 30 items per query
    final List<TransactionItem> all = [];
    final chunks = [for (var i = 0; i < txIds.length; i += 30) txIds.sublist(i, i + 30 < txIds.length ? i + 30 : txIds.length)];
    for (final chunk in chunks) {
      final snap = await _db
          .collection('transaction_items')
          .where('transaction_id', whereIn: chunk)
          .get();
      all.addAll(snap.docs.map(TransactionItem.fromFirestore));
    }
    return all;
  }

  // Stock ledger for date
  Future<void> logRawStockIn({
    required String ingredientId,
    required double qty,
    required String encodedBy,
  }) async {
    final id = _uuid.v4();
    final batch = _db.batch();

    batch.set(_db.collection('daily_stock').doc(id), {
      'ingredient_id': ingredientId,
      'date': Timestamp.now(),
      'qty_in': qty,
      'encoded_by': encodedBy,
    });

    batch.update(
      _db.collection('raw_ingredients').doc(ingredientId),
      {'current_stock': FieldValue.increment(qty)},
    );

    final ledgerId = _uuid.v4();
    batch.set(_db.collection('stock_ledger').doc(ledgerId), {
      'ref_id': id,
      'ingredient_id': ingredientId,
      'qty_change': qty,
      'type': 'raw_in',
      'created_at': Timestamp.now(),
      'encoded_by': encodedBy,
    });

    await batch.commit();
  }

  // Log Finished Stock — also deducts raw ingredients based on product recipe
  Future<void> logFinishedStock({
    required String productId,
    required double qty,
    required String encodedBy,
  }) async {
    final batch = _db.batch();

    // Update or create finished_stock doc
    final existing = await getFinishedStock(productId);
    if (existing != null) {
      batch.update(
        _db.collection('finished_stock').doc(productId),
        {'current_qty': FieldValue.increment(qty)},
      );
    } else {
      batch.set(_db.collection('finished_stock').doc(productId), {
        'current_qty': qty,
        'max_qty': 50.0,
        'low_stock_threshold': 5.0,
      });
    }

    // Finished stock ledger entry
    final ledgerId = _uuid.v4();
    batch.set(_db.collection('stock_ledger').doc(ledgerId), {
      'ref_id': productId,
      'product_id': productId,
      'qty_change': qty,
      'type': 'finished_in',
      'created_at': Timestamp.now(),
      'encoded_by': encodedBy,
    });

    await batch.commit();

    // Deduct raw ingredients based on recipe (after finished stock is committed)
    final recipeSnap = await _db
        .collection('products')
        .doc(productId)
        .collection('recipe')
        .get();

    if (recipeSnap.docs.isNotEmpty) {
      final ingBatch = _db.batch();
      for (final doc in recipeSnap.docs) {
        final item = RecipeItem.fromFirestore(doc);
        final deduct = item.amountPerUnit * qty;
        ingBatch.update(
          _db.collection('raw_ingredients').doc(item.ingredientId),
          {'current_stock': FieldValue.increment(-deduct)},
        );
        // Raw ledger entry for traceability
        final ingLedgerId = _uuid.v4();
        ingBatch.set(_db.collection('stock_ledger').doc(ingLedgerId), {
          'ref_id': productId,
          'ingredient_id': item.ingredientId,
          'qty_change': -deduct,
          'type': 'raw_used',
          'created_at': Timestamp.now(),
          'encoded_by': encodedBy,
        });
      }
      await ingBatch.commit();
    }
  }

  // Adjust stock (loss, missing, spoiled, correction)
  Future<void> adjustStock({
    required String itemId,
    required String itemType, // 'ingredient' | 'product'
    required double qtyDeduction,
    required String reason,
    required String encodedBy,
  }) async {
    final batch = _db.batch();
    
    if (itemType == 'ingredient') {
      batch.update(
        _db.collection('raw_ingredients').doc(itemId),
        {'current_stock': FieldValue.increment(-qtyDeduction)},
      );
    } else if (itemType == 'product') {
      batch.update(
        _db.collection('finished_stock').doc(itemId),
        {'current_qty': FieldValue.increment(-qtyDeduction)},
      );
    }

    final ledgerId = _uuid.v4();
    batch.set(_db.collection('stock_ledger').doc(ledgerId), {
      'ref_id': 'adjustment_${DateTime.now().millisecondsSinceEpoch}',
      if (itemType == 'ingredient') 'ingredient_id': itemId,
      if (itemType == 'product') 'product_id': itemId,
      'qty_change': -qtyDeduction,
      'type': 'stock_out',
      'reason': reason, // Optional tracking reason
      'created_at': Timestamp.now(),
      'encoded_by': encodedBy,
    });

    await batch.commit();
  }

  // Stock ledger for reports
  Stream<List<StockLedgerEntry>> streamTodayLedger() {
    final startOfDay = DateTime.now().copyWith(hour: 0, minute: 0, second: 0, millisecond: 0);
    return _db
        .collection('stock_ledger')
        .where('created_at', isGreaterThanOrEqualTo: Timestamp.fromDate(startOfDay))
        .snapshots()
        .map((s) => s.docs.map(StockLedgerEntry.fromFirestore).toList());
  }

  Stream<List<StockLedgerEntry>> streamLedgerForDate(DateTime date) {
    final start = date.copyWith(hour: 0, minute: 0, second: 0, millisecond: 0);
    final end = date.copyWith(hour: 23, minute: 59, second: 59, millisecond: 999);
    return _db
        .collection('stock_ledger')
        .where('created_at', isGreaterThanOrEqualTo: Timestamp.fromDate(start))
        .where('created_at', isLessThanOrEqualTo: Timestamp.fromDate(end))
        .snapshots()
        .map((s) => s.docs.map(StockLedgerEntry.fromFirestore).toList());
  }
}
