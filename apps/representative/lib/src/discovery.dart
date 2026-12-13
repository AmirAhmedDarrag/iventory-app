import 'dart:async';

import 'package:bonsoir/bonsoir.dart';
import 'package:flutter/foundation.dart';
import 'package:khazanti_protocol/khazanti_protocol.dart';

typedef Endpoint = ({String host, int port});

/// Looks for desktops on the local network. A result is only a hint about where
/// to knock: the pinned certificate decides whether it is ours.
Future<List<Endpoint>> discoverDesktops({Duration wait = const Duration(seconds: 3)}) async {
  final found = <Endpoint>[];
  final discovery = BonsoirDiscovery(type: serviceType);
  StreamSubscription<BonsoirDiscoveryEvent>? events;
  try {
    await discovery.initialize();
    events = discovery.eventStream!.listen((event) {
      if (event is BonsoirDiscoveryServiceFoundEvent) {
        unawaited(event.service.resolve(discovery.serviceResolver));
      } else if (event is BonsoirDiscoveryServiceResolvedEvent) {
        for (final host in event.service.hostAddresses) {
          found.add((host: host, port: event.service.port));
        }
      }
    });
    await discovery.start();
    await Future<void>.delayed(wait);
  } catch (error, stack) {
    FlutterError.reportError(FlutterErrorDetails(exception: error, stack: stack));
  } finally {
    await events?.cancel();
    if (!discovery.isStopped) await discovery.stop();
  }
  return found;
}
