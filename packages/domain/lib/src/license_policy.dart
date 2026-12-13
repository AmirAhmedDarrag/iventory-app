/// What the desktop may do in each licence state (docs/LICENSING.md §8).
/// Data is never deleted or hidden because of a licence.
library;

enum LicenseState { valid, grace, expired, revoked }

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
      LicenseState.valid || LicenseState.grace => true,
      LicenseState.expired || LicenseState.revoked => _alwaysAllowed.contains(action),
    };
