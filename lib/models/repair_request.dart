import 'json_helpers.dart';

/// Workflow stages BEFORE and AT booking.
/// These are NOT the repair-progress statuses.
enum RequestStage {
  pending, // request submitted, shop has not reviewed it
  accepted, // shop accepted, estimate being prepared
  estimateSent, // shop sent an estimate, customer must decide
  estimateRejected, // customer rejected the estimate
  rejected, // shop rejected the request
  booked, // customer accepted the estimate = confirmed booking
}

/// The 5 official repair-progress statuses (used after booking).
enum RepairStatus { received, diagnosing, repairing, ready, collected }

extension RepairStatusInfo on RepairStatus {
  String get label {
    switch (this) {
      case RepairStatus.received:
        return 'Received';
      case RepairStatus.diagnosing:
        return 'Diagnosing';
      case RepairStatus.repairing:
        return 'Repairing';
      case RepairStatus.ready:
        return 'Ready';
      case RepairStatus.collected:
        return 'Collected';
    }
  }

  String get description {
    switch (this) {
      case RepairStatus.received:
        return 'The shop has received the device.';
      case RepairStatus.diagnosing:
        return 'The technician is examining the device.';
      case RepairStatus.repairing:
        return 'The repair work is underway.';
      case RepairStatus.ready:
        return 'The device is ready for collection.';
      case RepairStatus.collected:
        return 'The customer has collected the device.';
    }
  }
}

extension RequestStageInfo on RequestStage {
  String get label {
    switch (this) {
      case RequestStage.pending:
        return 'Pending review';
      case RequestStage.accepted:
        return 'Accepted';
      case RequestStage.estimateSent:
        return 'Estimate sent';
      case RequestStage.estimateRejected:
        return 'Estimate rejected';
      case RequestStage.rejected:
        return 'Rejected';
      case RequestStage.booked:
        return 'Booked';
    }
  }
}

RepairStatus? repairStatusFromText(String? text) {
  if (text == null) return null;
  final t = text.trim().toLowerCase();
  for (final s in RepairStatus.values) {
    if (s.label.toLowerCase() == t) return s;
  }
  return null;
}

/// One repair request, together with its estimate and booking (if any).
/// The backend sends these joined together in "flattened" lists.
class RepairRequest {
  String requestId; // database id
  String id; // reference number shown to people (e.g. FIX-20261127-0001)
  String customerName;
  String customerPhone;
  String deviceType;
  String deviceModel;
  String problem;
  String shopId;
  String shopName;
  DateTime submittedAt;
  DateTime updatedAt;

  RequestStage stage;
  String? estimateId;
  String? bookingId;
  int? estimatedCost;
  String? estimatedTime;
  String? shopNotes;
  RepairStatus? status; // set once a booking exists

  RepairRequest({
    this.requestId = '',
    this.id = '',
    this.customerName = '',
    this.customerPhone = '',
    this.deviceType = '',
    this.deviceModel = '',
    this.problem = '',
    this.shopId = '',
    this.shopName = '',
    DateTime? submittedAt,
    DateTime? updatedAt,
    this.stage = RequestStage.pending,
    this.estimateId,
    this.bookingId,
    this.estimatedCost,
    this.estimatedTime,
    this.shopNotes,
    this.status,
  }) : submittedAt = submittedAt ?? DateTime.now(),
        updatedAt = updatedAt ?? submittedAt ?? DateTime.now();

  factory RepairRequest.fromJson(
      Map<String, dynamic> j, {
        String customerFallback = '',
        String shopFallback = '',
      }) {
    final requestStatus = str(j, ['request_status']).toLowerCase();
    final estimateStatus = str(j, ['estimate_status']).toLowerCase();
    final bookingId = strOrNull(j, ['booking_id']);
    final status = repairStatusFromText(
      strOrNull(j, [
        'current_repair_status',
        'repair_status',
        'booking_status',
      ]),
    );

    RequestStage stage;
    if (requestStatus == 'rejected') {
      stage = RequestStage.rejected;
    } else if (estimateStatus == 'accepted' ||
        bookingId != null ||
        status != null) {
      stage = RequestStage.booked;
    } else if (estimateStatus == 'rejected') {
      stage = RequestStage.estimateRejected;
    } else if (estimateStatus == 'sent') {
      stage = RequestStage.estimateSent;
    } else if (requestStatus == 'accepted') {
      stage = RequestStage.accepted;
    } else {
      stage = RequestStage.pending;
    }

    final requestId = str(j, ['request_id', 'id']);
    final submitted =
        dateOrNull(j, [
          'requested_at',
          'created_at',
          'submitted_at',
          'confirmed_at',
        ]) ??
            DateTime.now();
    final time = strOrNull(j, ['estimated_completion_time', 'estimated_time']);

    return RepairRequest(
      requestId: requestId,
      id: str(j, ['reference_number'], requestId),
      customerName: str(j, [
        'customer_name',
        'customer_full_name',
        'full_name',
      ], customerFallback),
      customerPhone: str(j, ['customer_phone', 'customer_contact']),
      deviceType: str(j, ['device_type']),
      deviceModel: str(j, ['device_model']),
      problem: str(j, ['problem_description', 'problem']),
      shopId: str(j, ['shop_id']),
      shopName: str(j, ['shop_name'], shopFallback),
      submittedAt: submitted,
      updatedAt:
      dateOrNull(j, [
        'updated_at',
        'confirmed_at',
        'booking_confirmed_at',
        'estimate_sent_at',
      ]) ??
          submitted,
      stage: stage,
      estimateId: strOrNull(j, ['estimate_id']),
      bookingId: bookingId,
      estimatedCost: intOrNull(j, ['estimated_cost', 'estimate_cost']),
      estimatedTime: time == null ? null : prettyTime(time),
      shopNotes: strOrNull(j, ['business_notes']),
      status: status,
    );
  }

  bool get isBooked => stage == RequestStage.booked;
  bool get isCompleted => isBooked && status == RepairStatus.collected;
  bool get isInProgress => isBooked && status != RepairStatus.collected;

  /// Applies data from GET /estimates/request/:requestId.
  void applyEstimate(Map<String, dynamic> j) {
    estimateId = strOrNull(j, ['estimate_id', 'id']) ?? estimateId;
    estimatedCost = intOrNull(j, ['estimated_cost']) ?? estimatedCost;
    final time = strOrNull(j, ['estimated_completion_time']);
    if (time != null) estimatedTime = prettyTime(time);
    shopNotes = strOrNull(j, ['business_notes']) ?? shopNotes;

    final es = str(j, ['estimate_status']).toLowerCase();
    if (stage != RequestStage.booked && stage != RequestStage.rejected) {
      if (es == 'sent') {
        stage = RequestStage.estimateSent;
      } else if (es == 'accepted') {
        stage = RequestStage.booked;
      } else if (es == 'rejected') {
        stage = RequestStage.estimateRejected;
      }
    }
  }

  /// Fills empty fields from another copy of the same request.
  void fillMissingFrom(RepairRequest o) {
    if (requestId.isEmpty) requestId = o.requestId;
    if (id.isEmpty) id = o.id;
    if (customerName.isEmpty) customerName = o.customerName;
    if (customerPhone.isEmpty) customerPhone = o.customerPhone;
    if (deviceType.isEmpty) deviceType = o.deviceType;
    if (deviceModel.isEmpty) deviceModel = o.deviceModel;
    if (problem.isEmpty) problem = o.problem;
    if (shopId.isEmpty) shopId = o.shopId;
    if (shopName.isEmpty) shopName = o.shopName;
    estimateId ??= o.estimateId;
    bookingId ??= o.bookingId;
    estimatedCost ??= o.estimatedCost;
    estimatedTime ??= o.estimatedTime;
    shopNotes ??= o.shopNotes;
  }

  /// Copies fresh data from the server into this object, so screens that are
  /// already open keep pointing at the same (now updated) object.
  void updateFrom(RepairRequest f) {
    fillMissingFromNew(f);
    stage = f.stage;
    status = f.status ?? status;
    updatedAt = f.updatedAt;
  }

  void fillMissingFromNew(RepairRequest f) {
    if (f.requestId.isNotEmpty) requestId = f.requestId;
    if (f.id.isNotEmpty) id = f.id;
    if (f.customerName.isNotEmpty) customerName = f.customerName;
    if (f.customerPhone.isNotEmpty) customerPhone = f.customerPhone;
    if (f.deviceType.isNotEmpty) deviceType = f.deviceType;
    if (f.deviceModel.isNotEmpty) deviceModel = f.deviceModel;
    if (f.problem.isNotEmpty) problem = f.problem;
    if (f.shopId.isNotEmpty) shopId = f.shopId;
    if (f.shopName.isNotEmpty) shopName = f.shopName;
    estimateId = f.estimateId ?? estimateId;
    bookingId = f.bookingId ?? bookingId;
    estimatedCost = f.estimatedCost ?? estimatedCost;
    estimatedTime = f.estimatedTime ?? estimatedTime;
    shopNotes = f.shopNotes ?? shopNotes;
  }
}