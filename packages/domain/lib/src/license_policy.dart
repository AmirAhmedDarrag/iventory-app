/// What the desktop may do in each licence state (docs/LICENSING.md §8).
/// Data is never deleted or hidden because of a licence.
library;

enum LicenseState { unlicensed, notStarted, valid, expiringSoon, grace, expired, revoked, otherComputer }

enum ProtectedAction {
  view,
  exportData,
  backup,
  restore,
  importLicense,
  receiveFieldUploads,
  createDocuments,
  postTransactions,
  manageTrips,
  pairDevices,
}

const _alwaysAllowed = {
  ProtectedAction.view,
  ProtectedAction.exportData,
  ProtectedAction.backup,
  ProtectedAction.restore,
  ProtectedAction.importLicense,
  ProtectedAction.receiveFieldUploads,
};

bool isAllowed(LicenseState state, ProtectedAction action) => switch (state) {
      LicenseState.valid || LicenseState.expiringSoon || LicenseState.grace => true,
      _ => _alwaysAllowed.contains(action),
    };
