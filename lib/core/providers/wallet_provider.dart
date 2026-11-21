import 'package:flutter/foundation.dart';
import '../network/api_service.dart';
import 'app_state_provider.dart';

class Transaction {
  final String id;
  final String description;
  final int amount;
  final String type;
  final String createdAt;

  Transaction({
    required this.id,
    required this.description,
    required this.amount,
    required this.type,
    required this.createdAt,
  });

  factory Transaction.fromJson(Map<String, dynamic> json) {
    return Transaction(
      id: json['id']?.toString() ?? '',
      description: json['description'] ?? 'Transaction',
      amount: json['amount'] ?? 0,
      type: json['type'] ?? 'CREDIT',
      createdAt: json['createdAt'] ?? '',
    );
  }
}

class WalletProvider with ChangeNotifier {
  final ApiService _apiService = ApiService();
  final AppStateProvider _appStateProvider;

  bool _isLoading = false;
  String? _errorMessage;
  List<Transaction> _transactions = [];

  WalletProvider(this._appStateProvider);

  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  List<Transaction> get transactions => _transactions;

  Future<void> fetchTransactions() async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final response = await _apiService.get('/wallet/transactions');
      _transactions = (response['data'] as List)
          .map((t) => Transaction.fromJson(t))
          .toList();
    } on ApiException catch (e) {
      _errorMessage = e.message;
    } catch (e) {
      _errorMessage = e.toString().replaceAll('Exception: ', '').trim();
    }

    _isLoading = false;
    notifyListeners();
  }

  Future<bool> addRewardCoins(int amount) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final response = await _apiService.post('/wallet/reward', {});
      // Use the backend's authoritative balance for immediate UI update
      final data = response['data'];
      if (data != null && data['balance'] != null) {
        _appStateProvider.updateCoinsOptimistically(data['balance']);
      }
      // Refresh transactions and user profile to fully sync with backend
      await fetchTransactions();
      await _appStateProvider.fetchUserProfile();
      _isLoading = false;
      notifyListeners();
      return true;
    } on ApiException catch (e) {
      _errorMessage = e.message;
      _isLoading = false;
      notifyListeners();
      return false;
    } catch (e) {
      _errorMessage = e.toString().replaceAll('Exception: ', '').trim();
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }
}
