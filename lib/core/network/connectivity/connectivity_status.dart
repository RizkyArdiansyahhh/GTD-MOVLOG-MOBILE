/// Network connectivity status as detected by the device transport listener.
///
/// Note: [online] represents network interface availability (e.g. Wi-Fi, cellular, ethernet),
/// but does NOT guarantee actual internet or remote API reachability.
/// True reachability remains determined by API calls executed via ApiClient.
enum ConnectivityStatus {
  /// Initial or indeterminate state before platform connectivity check completes.
  unknown,

  /// Device has no active network interfaces.
  offline,

  /// Device has at least one active network interface (Wi-Fi, cellular, ethernet, etc.).
  online,
}
