import 'dart:async';
import 'package:flutter/material.dart';
import '../models/raw_ingredient.dart';
import '../models/finished_stock.dart';
import '../models/product.dart';
import '../services/firestore_service.dart';

class StockProvider extends ChangeNotifier {
  final FirestoreService _fs;

  List<RawIngredient> _rawIngredients = [];
  List<FinishedStock> _finishedStock = [];
  List<Product> _products = [];
  StreamSubscription? _rawSub, _finishedSub, _productSub;

  StockProvider(this._fs) {
    _rawSub = _fs.streamRawIngredients().listen((list) {
      _rawIngredients = list;
      notifyListeners();
    });
    _finishedSub = _fs.streamFinishedStock().listen((list) {
      _finishedStock = list;
      notifyListeners();
    });
    _productSub = _fs.streamProducts().listen((list) {
      _products = list;
      notifyListeners();
    });
  }

  List<RawIngredient> get rawIngredients => _rawIngredients;
  List<FinishedStock> get finishedStock => _finishedStock;
  List<Product> get products => _products;

  List<RawIngredient> get lowStockIngredients =>
      _rawIngredients.where((i) => i.isLow).toList();

  List<FinishedStock> get lowFinishedStock =>
      _finishedStock.where((f) => f.isLow).toList();

  Product? productById(String id) =>
      _products.where((p) => p.id == id).firstOrNull;

  FinishedStock? finishedById(String id) =>
      _finishedStock.where((f) => f.productId == id).firstOrNull;

  @override
  void dispose() {
    _rawSub?.cancel();
    _finishedSub?.cancel();
    _productSub?.cancel();
    super.dispose();
  }
}
