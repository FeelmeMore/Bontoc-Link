// lib/data/reservations_data.dart
class Reservation {
  String id;
  String propertyTitle;
  String clientName;
  DateTime date;
  String status; // pending | approved | rejected

  Reservation({
    required this.id,
    required this.propertyTitle,
    required this.clientName,
    required this.date,
    this.status = 'pending',
  });
}

class ReservationsData {
  static final List<Reservation> _reservations = [];

  static List<Reservation> get reservations => _reservations;

  static void addReservation(Reservation r) => _reservations.add(r);
  static void updateReservation(int idx, Reservation r) {
    if (idx >= 0 && idx < _reservations.length) _reservations[idx] = r;
  }

  static void removeReservationAt(int idx) {
    if (idx >= 0 && idx < _reservations.length) _reservations.removeAt(idx);
  }

  static int pendingCount() => _reservations.where((r) => r.status == 'pending').length;
}
