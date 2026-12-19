import 'dart:async';

import 'package:crossword_domain/crossword_domain.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'domain_events.g.dart';

/// Broadcasts domain events (puzzle started or completed, hint requested)
/// to the policies that react to them, such as the future `AdPolicy`.
final class DomainEventBus {
  final _controller = StreamController<DomainEvent>.broadcast();

  /// Events as they happen.
  Stream<DomainEvent> get events => _controller.stream;

  /// Publishes [event] to every listener.
  void publish(DomainEvent event) => _controller.add(event);

  /// Closes the stream.
  Future<void> dispose() => _controller.close();
}

/// The app-wide event bus.
@Riverpod(keepAlive: true)
DomainEventBus domainEventBus(Ref ref) {
  final bus = DomainEventBus();
  ref.onDispose(bus.dispose);
  return bus;
}
