import 'dart:async';

import 'package:bonsoir/bonsoir.dart';
import 'package:flutter/foundation.dart';
import 'package:khazanti_protocol/khazanti_protocol.dart';

typedef Endpoint = ({String host, int port});

/// Looks for the computer on the local network, after its address changed. What
/// answers is only a hint about where to knock: the pinned certificate decides
/// whether it is ours. A computer on Windows does not announce itself.
Future<List<Endpoint>> discoverDesktops({Duration wait = const Duration(seconds: 3)}) async {
  final found = <Endpoint>[];
  final discovery = BonsoirDiscovery(type: serviceType);
  StreamSubscription<BonsoirDiscoveryEvent>? events;
  try {
    await discovery.ready;
    events = discovery.eventStream!.listen((event) {
      final service = event.service;
      if (event.type == BonsoirDiscoveryEventType.discoveryServiceFound) {
        unawaited(service!.resolve(discovery.serviceResolver));
      } else if (service is ResolvedBonsoirService && service.host != null) {
        found.add((host: service.host!, port: service.port));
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
