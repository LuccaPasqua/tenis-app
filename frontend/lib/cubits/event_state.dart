import 'package:flutter_application_1/models/event.dart';

sealed class EventState {}

final class EventInitial extends EventState {}

final class EventLoading extends EventState {}

class EventLoaded extends EventState {
  final List<EventModel> events;

  EventLoaded(this.events);
}

class EventError extends EventState {
  final String message;
  final List<EventModel> events;

  EventError(this.message, {this.events = const []});
}
