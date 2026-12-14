/// Whether the desktop opens in each licence state (docs/LICENSING.md §8).
/// Data is never deleted because of a licence; it waits for the next one.
library;

enum LicenseState { unlicensed, notStarted, valid, expiringSoon, expired, revoked, otherComputer }

extension LicenseAccess on LicenseState {
  /// Anything else shows the activation page and nothing more.
  bool get isActive => this == LicenseState.valid || this == LicenseState.expiringSoon;
}
