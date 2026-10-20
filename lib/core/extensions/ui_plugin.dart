import 'package:flutter/widgets.dart';

import 'plugin_contract.dart';

/// Screen factories are compiled and reviewed with the Flutter application.
abstract interface class OfUiPlugin implements OfPlugin {
  Widget buildPage(PluginContext data);
}
