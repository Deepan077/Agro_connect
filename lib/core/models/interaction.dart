/// Business interaction types for AgroConnect platform
enum InteractionType {
  hireRequest('hire_request'),
  orderRequest('order_request'),
  rentalRequest('rental_request'),
  hireResponse('hire_response'),
  orderResponse('order_response'),
  rentalResponse('rental_response');

  const InteractionType(this.value);
  final String value;
}

/// Represents business interactions between users (hiring, orders, rentals)
class Interaction {
  final String id;
  final String senderId;
  final String receiverId;
  final String message;
  final InteractionType interactionType;
  final String status;
  final DateTime? createdAt;
  final Map<String, dynamic>? metadata; // For additional business data

  Interaction({
    required this.id,
    required this.senderId,
    required this.receiverId,
    required this.message,
    required this.interactionType,
    required this.status,
    this.createdAt,
    this.metadata,
  });

  factory Interaction.fromMap(Map<String, dynamic> map) {
    // Parse interaction type from string
    InteractionType type = InteractionType.hireRequest; // default
    final typeString = map['interaction_type'] ?? '';
    for (final t in InteractionType.values) {
      if (t.value == typeString) {
        type = t;
        break;
      }
    }

    return Interaction(
      id: map['id'].toString(),
      senderId: map['sender_id'] ?? '',
      receiverId: map['receiver_id'] ?? '',
      message: map['message'] ?? '',
      interactionType: type,
      status: map['status'] ?? '',
      createdAt:
          map['created_at'] != null ? DateTime.parse(map['created_at']) : null,
      metadata: map['metadata'] as Map<String, dynamic>?,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'sender_id': senderId,
      'receiver_id': receiverId,
      'message': message,
      'interaction_type': interactionType.value,
      'status': status,
      'created_at': createdAt?.toIso8601String(),
      'metadata': metadata,
    };
  }

  /// Check if this is a hiring-related interaction
  bool get isHiringRelated =>
      interactionType == InteractionType.hireRequest ||
      interactionType == InteractionType.hireResponse;

  /// Check if this is an order-related interaction
  bool get isOrderRelated =>
      interactionType == InteractionType.orderRequest ||
      interactionType == InteractionType.orderResponse;

  /// Check if this is a rental-related interaction
  bool get isRentalRelated =>
      interactionType == InteractionType.rentalRequest ||
      interactionType == InteractionType.rentalResponse;
}
