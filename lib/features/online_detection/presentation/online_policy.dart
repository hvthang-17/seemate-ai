import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../settings/presentation/assistance_preferences_provider.dart';
import '../domain/online_detection.dart';

enum OnlineNetwork { offline, wifi, wifiNoInternet, other }

abstract interface class OnlineNetworkMonitor {
  Future<OnlineNetwork> current();
  Stream<OnlineNetwork> get changes;
}

final onlineNetworkMonitorProvider = Provider<OnlineNetworkMonitor>(
  (_) => const AndroidOnlineNetworkMonitor(),
);

final onlineNetworkChangesProvider = StreamProvider.autoDispose<OnlineNetwork>(
  (ref) => ref.watch(onlineNetworkMonitorProvider).changes,
);

class AndroidOnlineNetworkMonitor implements OnlineNetworkMonitor {
  const AndroidOnlineNetworkMonitor();

  static const _method = MethodChannel('seemate/online_network');
  static const _events = EventChannel('seemate/online_network_changes');

  @override
  Future<OnlineNetwork> current() async {
    try {
      return _parse(await _method.invokeMethod<String>('current'));
    } on PlatformException {
      return OnlineNetwork.offline;
    } on MissingPluginException {
      return OnlineNetwork.offline;
    }
  }

  @override
  Stream<OnlineNetwork> get changes =>
      _events.receiveBroadcastStream().map(_parse);

  static OnlineNetwork _parse(Object? value) => switch (value) {
    'wifi' => OnlineNetwork.wifi,
    'wifiNoInternet' => OnlineNetwork.wifiNoInternet,
    'other' => OnlineNetwork.other,
    _ => OnlineNetwork.offline,
  };
}

OnlineFailure? checkOnlinePolicy(Ref ref, OnlineNetwork network) {
  if (ref.read(onlinePolicySavingProvider)) return OnlineFailure.notAllowed;
  final preferences = ref.read(assistancePreferencesProvider).asData?.value;
  if (preferences?.onlineEnabled != true) return OnlineFailure.notAllowed;
  return switch (network) {
    OnlineNetwork.offline => OnlineFailure.network,
    OnlineNetwork.wifiNoInternet => OnlineFailure.wifiNoInternet,
    OnlineNetwork.other when preferences!.onlineWifiOnly =>
      OnlineFailure.wifiRequired,
    _ => null,
  };
}
