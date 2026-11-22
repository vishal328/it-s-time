import 'package:connectivity_plus/connectivity_plus.dart';

class AppUtils {
  Future<bool> internetAccess() async {
    final List<ConnectivityResult> connectivityResult = await (Connectivity()
        .checkConnectivity());
    return connectivityResult.hasConnectivity;
  }
}
