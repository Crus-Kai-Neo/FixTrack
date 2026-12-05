import 'dart:async';
import 'package:flutter/foundation.dart';
import '../models/app_notification.dart';
import '../models/app_user.dart';
import '../models/json_helpers.dart';
import '../models/repair_request.dart';
import '../models/shop.dart';
import 'api_service.dart';

export '../models/app_user.dart';
export 'api_service.dart' show ApiException;

/// The app's single source of data. Screens read from here and call its
/// methods; this class talks to the backend through [ApiService].
class AppService extends ChangeNotifier {
  AppService._();
  static final AppService instance = AppService._();

  final ApiService _api = ApiService.instance;

  AppUser? user;
  Shop? shop; // the repair shop owned by a logged-in business
  List<Shop> shops = [];
  List<RepairRequest> requests = []; // customer: own / business: incoming
  List<RepairRequest> bookings = []; // business: confirmed repairs
  List<AppNotification> notifications = [];

  bool loading = false;
  String? loadError;
  // ------------------------------------------------------ pop-up notifications

  final StreamController<AppNotification> _popupController =
  StreamController<AppNotification>.broadcast();
  final Set<String> _seenNotificationIds = {};
  bool _notificationsPrimed = false;
  Timer? _pollTimer;

  /// New notifications that should be shown as a pop-up banner.
  Stream<AppNotification> get popups => _popupController.stream;

  /// Checks the server for new notifications every 15 seconds.
  void startPolling() {
    if (_pollTimer != null) return;
    _pollTimer = Timer.periodic(
        const Duration(seconds: 15), (_) => pollNotifications());
  }

  void stopPolling() {
    _pollTimer?.cancel();
    _pollTimer = null;
  }

  /// Reloads only the notifications (quiet: never shows errors).
  Future<void> pollNotifications() async {
    if (!isLoggedIn) return;
    try {
      await _loadNotifications();
      _announceNew();
      notifyListeners();
    } catch (_) {
      // Ignore: the next check will try again.
    }
  }

  /// Sends pop-ups for notifications we have not seen yet.
  void _announceNew() {
    if (!_notificationsPrimed) {
      // First load after login: remember what already exists and show
      // one short summary instead of many old pop-ups.
      _notificationsPrimed = true;
      for (final n in notifications) {
        _seenNotificationIds.add(n.id);
      }
      final unread = unreadCount;
      if (unread > 0) {
        _popupController.add(AppNotification(
          id: 'summary',
          requestId: null,
          message: unread == 1
              ? 'You have 1 unread notification.'
              : 'You have $unread unread notifications.',
          time: DateTime.now(),
          isRead: true,
        ));
      }
      return;
    }
    // Oldest first, so pop-ups appear in the order things happened.
    for (final n in myNotifications.reversed) {
      if (_seenNotificationIds.add(n.id) && !n.isRead) {
        _popupController.add(n);
      }
    }
  }

  // ------------------------------------------------------------ simple getters

  bool get isLoggedIn => _api.token != null && user != null;
  UserRole get role => user?.role ?? UserRole.customer;
  String get userName => user?.fullName ?? '';
  String get userEmail => user?.email ?? '';

  List<RepairRequest> get customerRequests => _newestFirst(requests);
  List<RepairRequest> get shopRequests => _newestFirst(requests);
  List<RepairRequest> get shopBookings => _newestFirst(bookings);

  List<AppNotification> get myNotifications {
    final list = List<AppNotification>.from(notifications);
    list.sort((a, b) => b.time.compareTo(a.time));
    return list;
  }

  int get unreadCount => notifications.where((n) => !n.isRead).length;

  Shop? shopByIdOrNull(String id) {
    for (final s in shops) {
      if (s.id == id) return s;
    }
    return null;
  }

  List<RepairRequest> _newestFirst(List<RepairRequest> list) {
    final copy = List<RepairRequest>.from(list);
    copy.sort((a, b) => b.submittedAt.compareTo(a.submittedAt));
    return copy;
  }

  // ------------------------------------------------------------------- session

  Future<void> login(String email, String password) async {
    final data = await _api.post('/auth/login',
        body: {'email': email, 'password': password}, auth: false);
    _startSession(data);
    await refreshAll();
  }

  Future<void> register({
    required String fullName,
    required String email,
    required String phone,
    required String password,
    required UserRole role,
    String? shopName,
    String? address,
  }) async {
    final data = await _api.post('/auth/register',
        body: {
          'full_name': fullName,
          'email': email,
          'phone': phone,
          'password': password,
          'role': role == UserRole.business ? 'Business' : 'Customer',
        },
        auth: false);
    _startSession(data);

    if (role == UserRole.business) {
      try {
        await _api.post('/shops', body: {
          'shop_name': shopName ?? fullName,
          'address': address ?? '',
          'contact_phone': phone,
        });
      } on ApiException catch (e) {
        throw ApiException(
            'Your account was created, but the shop could not be saved: ${e.message}');
      }
    }
    await refreshAll();
  }

  void _startSession(dynamic data) {
    if (data is! Map) {
      throw ApiException('Unexpected response from the server.');
    }
    final map = Map<String, dynamic>.from(data);
    final userData = map['user'];
    final token = map['token']?.toString();
    if (userData is! Map || token == null) {
      throw ApiException('Unexpected response from the server.');
    }
    _api.token = token;
    user = AppUser.fromJson(Map<String, dynamic>.from(userData));
    shop = null;
    shops = [];
    requests = [];
    bookings = [];
    notifications = [];
    loadError = null;
    _seenNotificationIds.clear();
    _notificationsPrimed = false;
    notifyListeners();
    notifyListeners();
  }

  void logout() {
    stopPolling();
    _seenNotificationIds.clear();
    _notificationsPrimed = false;
    _api.token = null;
    _api.token = null;
    user = null;
    shop = null;
    shops = [];
    requests = [];
    bookings = [];
    notifications = [];
    loadError = null;
    loading = false;
    notifyListeners();
  }

  // ------------------------------------------------------------------- loading

  /// Reloads everything the current user needs. Never throws:
  /// problems are stored in [loadError] so screens can show them.
  Future<void> refreshAll() async {
    if (!isLoggedIn) return;
    loading = true;
    loadError = null;
    notifyListeners();

    String? error;
    Future<void> step(Future<void> Function() fn) async {
      try {
        await fn();
      } on ApiException catch (e) {
        error ??= e.message;
      } catch (e) {
        error ??= 'Something went wrong while loading data.';
        if (kDebugMode) debugPrint('[AppService] $e');
      }
    }

    await step(_loadShops);
    if (role == UserRole.business) {
      await step(_loadBusinessData);
    } else {
      await step(_loadCustomerRequests);
    }
    await step(_loadNotifications);
    _announceNew();
    startPolling();

    loadError = error;
    loading = false;
    notifyListeners();
  }

  Future<void> _loadShops() async {
    final data = await _api.get('/shops', auth: false);
    shops = asMapList(data).map((j) => Shop.fromJson(j)).toList();
  }

  Future<void> _loadCustomerRequests() async {
    final data = await _api.get('/requests/my-requests');
    final fresh = asMapList(data)
        .map((j) => RepairRequest.fromJson(j, customerFallback: userName))
        .toList();
    requests = _reuse(requests, fresh);
  }

  Future<void> _loadBusinessData() async {
    final mine = asMapList(await _api.get('/shops/my-shops'));
    if (mine.isEmpty) {
      shop = null;
      requests = [];
      bookings = [];
      throw ApiException('No repair shop is linked to this account yet.');
    }
    shop = Shop.fromJson(mine.first);
    final id = shop!.id;

    final freshRequests = asMapList(await _api.get('/requests/shop/$id'))
        .map((j) => RepairRequest.fromJson(j))
        .toList();
    final freshBookings = asMapList(await _api.get('/bookings/shop/$id'))
        .map((j) => RepairRequest.fromJson(j))
        .toList();

    // The two lists describe the same repairs: share what each one knows.
    for (final b in freshBookings) {
      final match = _findMatch(freshRequests, b);
      if (match != null) {
        b.fillMissingFrom(match);
        match.bookingId ??= b.bookingId;
        match.status ??= b.status;
        match.stage = RequestStage.booked;
        match.fillMissingFrom(b);
      }
    }

    requests = _reuse(requests, freshRequests);
    bookings = _reuse(bookings, freshBookings);
  }

  Future<void> _loadNotifications() async {
    final data = await _api.get('/notifications');
    final list = data is Map ? data['notifications'] : data;
    notifications =
        asMapList(list).map((j) => AppNotification.fromJson(j)).toList();
  }

  RepairRequest? _findMatch(List<RepairRequest> list, RepairRequest r) {
    for (final o in list) {
      final sameRequest = o.requestId.isNotEmpty && o.requestId == r.requestId;
      final sameRef = o.id.isNotEmpty && o.id == r.id;
      final sameBooking =
          o.bookingId != null && o.bookingId == r.bookingId;
      if (sameRequest || sameRef || sameBooking) return o;
    }
    return null;
  }

  /// Keeps existing objects (and updates them) so open screens stay in sync.
  List<RepairRequest> _reuse(List<RepairRequest> old, List<RepairRequest> fresh) {
    final result = <RepairRequest>[];
    for (final f in fresh) {
      final existing = _findMatch(old, f);
      if (existing != null) {
        existing.updateFrom(f);
        result.add(existing);
      } else {
        result.add(f);
      }
    }
    return result;
  }

  Future<void> _tryRefresh(Future<void> Function() fn) async {
    try {
      await fn();
    } catch (_) {
      // The action itself worked; the next refresh will fix the list.
    }
    notifyListeners();
  }

  // ---------------------------------------------------------- customer actions

  Future<RepairRequest> submitRequest({
    required String deviceType,
    required String deviceModel,
    required String problem,
    required Shop shop,
  }) async {
    final data = await _api.post('/requests', body: {
      'shop_id': idValue(shop.id),
      'device_type': deviceType,
      'device_model': deviceModel,
      'problem_description': problem,
    });
    final map = data is Map ? Map<String, dynamic>.from(data) : <String, dynamic>{};
    final created = RepairRequest.fromJson(map,
        customerFallback: userName, shopFallback: shop.name);
    created.fillMissingFrom(RepairRequest(
      customerName: userName,
      deviceType: deviceType,
      deviceModel: deviceModel,
      problem: problem,
      shopId: shop.id,
      shopName: shop.name,
    ));
    await _tryRefresh(_loadCustomerRequests);
    return created;
  }

  Future<void> loadEstimate(RepairRequest r) async {
    final data = await _api.get('/estimates/request/${r.requestId}');
    if (data is Map) {
      r.applyEstimate(Map<String, dynamic>.from(data));
      notifyListeners();
    }
  }

  Future<void> respondToEstimate(RepairRequest r, {required bool accept}) async {
    if (r.estimateId == null) await loadEstimate(r);
    final estimateId = r.estimateId;
    if (estimateId == null) {
      throw ApiException('Could not find the estimate for this request.');
    }
    await _api.patch('/estimates/$estimateId/respond',
        body: {'estimate_status': accept ? 'Accepted' : 'Rejected'});
    r.stage = accept ? RequestStage.booked : RequestStage.estimateRejected;
    if (accept) r.status ??= RepairStatus.received;
    notifyListeners();
    await _tryRefresh(_loadCustomerRequests);
  }

  // ------------------------------------------------------------ business actions

  Future<void> acceptRequest(RepairRequest r) async {
    await _api.patch('/requests/${r.requestId}/status',
        body: {'request_status': 'Accepted'});
    r.stage = RequestStage.accepted;
    notifyListeners();
  }

  Future<void> rejectRequest(RepairRequest r) async {
    await _api.patch('/requests/${r.requestId}/status',
        body: {'request_status': 'Rejected'});
    r.stage = RequestStage.rejected;
    notifyListeners();
  }

  Future<void> sendEstimate(
      RepairRequest r, int cost, String time, String notes) async {
    await _api.post('/estimates', body: {
      'request_id': idValue(r.requestId),
      'estimated_cost': cost,
      'estimated_completion_time': time,
      if (notes.isNotEmpty) 'business_notes': notes,
    });
    r.estimatedCost = cost;
    r.estimatedTime = time;
    r.shopNotes = notes.isEmpty ? null : notes;
    r.stage = RequestStage.estimateSent;
    notifyListeners();
    await _tryRefresh(_loadBusinessData);
  }

  Future<void> updateStatus(RepairRequest r, RepairStatus newStatus) async {
    if (r.bookingId == null) {
      final data = await _api.get('/requests/${r.requestId}');
      if (data is Map) {
        r.bookingId = strOrNull(Map<String, dynamic>.from(data), ['booking_id']);
      }
    }
    final bookingId = r.bookingId;
    if (bookingId == null) {
      throw ApiException('Could not find the booking for this repair.');
    }
    await _api.patch('/bookings/$bookingId/status',
        body: {'repair_status': newStatus.label});
    r.status = newStatus;
    r.updatedAt = DateTime.now();
    notifyListeners();
    await _tryRefresh(_loadBusinessData);
  }

  // ------------------------------------------------------------- notifications

  Future<void> markRead(AppNotification n) async {
    if (n.isRead) return;
    n.isRead = true;
    notifyListeners();
    try {
      await _api.patch('/notifications/${n.id}/read');
    } catch (_) {
      n.isRead = false;
      notifyListeners();
    }
  }

  Future<void> markAllRead() async {
    for (final n in notifications) {
      n.isRead = true;
    }
    notifyListeners();
    try {
      await _api.patch('/notifications/read-all');
    } catch (_) {
      // Will be corrected on the next refresh.
    }
  }
}
