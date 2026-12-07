class HoldResponse {
  final String reservationId;
  final String status;
  final DateTime holdExpiresAt;
  final String amount;
  final String currency;

  const HoldResponse({
    required this.reservationId,
    required this.status,
    required this.holdExpiresAt,
    required this.amount,
    required this.currency,
  });

  factory HoldResponse.fromJson(Map<String, dynamic> json) {
    return HoldResponse(
      reservationId: json['reservation_id'] as String,
      status: json['status'] as String,
      holdExpiresAt: DateTime.parse(json['hold_expires_at'] as String),
      amount: json['amount'] as String,
      currency: json['currency'] as String,
    );
  }
}
