import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:lioby/firestore/firebase_service.dart';
import 'package:lioby/firestore/firestore_data_schema.dart';

class AppointmentsStore extends ChangeNotifier {
  final List<AppointmentData> _appointments = [];
  StreamSubscription? _appointmentsSubscription;
  bool _isLoading = false;
  String? _childId;

  List<AppointmentData> get appointments => List.unmodifiable(_appointments);
  bool get isLoading => _isLoading;

  @override
  void dispose() {
    _appointmentsSubscription?.cancel();
    super.dispose();
  }

  void clear() {
    _appointmentsSubscription?.cancel();
    _appointments.clear();
    _isLoading = false;
    _childId = null;
    notifyListeners();
  }

  void initializeFirebaseListeners(String childId) {
    _childId = childId;
    _appointmentsSubscription?.cancel();
    _isLoading = true;
    notifyListeners();

    _appointmentsSubscription = FirebaseService.getAppointmentsStream(childId: childId).listen((appointmentsList) {
      _appointments.clear();
      _appointments.addAll(appointmentsList);
      _isLoading = false;
      notifyListeners();
    }, onError: (e) {
      debugPrint('Appointments stream error: $e');
      _isLoading = false;
      notifyListeners();
    });
  }

  Future<void> addAppointment({
    required String title,
    required DateTime date,
    String? description,
    String? location,
    String? doctorName,
    bool isImportant = false,
  }) async {
    final appointment = AppointmentData(
      id: FirebaseService.generateId(),
      title: title,
      date: date,
      createdAt: DateTime.now(),
      description: description,
      location: location,
      doctorName: doctorName,
      isImportant: isImportant,
    );

    final childId = _childId;
    if (childId == null) return;

    try {
      await FirebaseService.addAppointment(appointment, childId: childId);
    } catch (e) {
      debugPrint('Error adding appointment: $e');
      _appointments.add(appointment);
      _appointments.sort((a, b) => a.date.compareTo(b.date));
      notifyListeners();
    }
  }

  Future<void> updateAppointment(AppointmentData appointment) async {
    final childId = _childId;
    if (childId == null) return;
    try {
      await FirebaseService.updateAppointment(appointment, childId: childId);
    } catch (e) {
      debugPrint('Error updating appointment: $e');
      final index = _appointments.indexWhere((a) => a.id == appointment.id);
      if (index != -1) {
        _appointments[index] = appointment;
        notifyListeners();
      }
    }
  }

  Future<void> deleteAppointment(String appointmentId) async {
    final childId = _childId;
    if (childId == null) return;
    try {
      await FirebaseService.deleteAppointment(childId, appointmentId);
    } catch (e) {
      debugPrint('Error deleting appointment: $e');
      _appointments.removeWhere((a) => a.id == appointmentId);
      notifyListeners();
    }
  }

  Future<void> markAppointmentCompleted(String appointmentId, bool completed) async {
    final appointment = _appointments.firstWhere((a) => a.id == appointmentId);
    final updatedAppointment = AppointmentData(
      id: appointment.id,
      title: appointment.title,
      date: appointment.date,
      createdAt: appointment.createdAt,
      description: appointment.description,
      location: appointment.location,
      doctorName: appointment.doctorName,
      isCompleted: completed,
      isImportant: appointment.isImportant,
    );

    await updateAppointment(updatedAppointment);
  }

  List<AppointmentData> getUpcomingAppointments() {
    final now = DateTime.now();
    return _appointments.where((a) => a.date.isAfter(now) && !a.isCompleted).toList();
  }

  List<AppointmentData> getTodayAppointments() {
    final today = DateTime.now();
    final startOfDay = DateTime(today.year, today.month, today.day);
    final endOfDay = startOfDay.add(const Duration(days: 1));
    
    return _appointments.where((a) => 
      a.date.isAfter(startOfDay) && a.date.isBefore(endOfDay)
    ).toList();
  }
}