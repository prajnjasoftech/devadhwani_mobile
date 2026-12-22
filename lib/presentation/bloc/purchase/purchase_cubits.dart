import 'package:dartz/dartz.dart';

import '../../../data/models/purchase_model.dart';
import '../../../data/models/spend_shared.dart';
import '../../../domain/repositories/lookup_repository.dart';
import '../../../domain/repositories/purchase_repository.dart';
import '../common/entity_form_cubit.dart';
import '../common/paged_list_cubit.dart';
import '../common/spend_form_cubit.dart';
import '../common/spend_overview_cubit.dart';

/// Dropdown keys used by the purchase screens.
class PurchaseLookups {
  PurchaseLookups._();

  static const vendors = 'vendors';
  static const categories = 'categories';
  static const purposes = 'purposes';

  static Map<String, LookupLoader> loaders(PurchaseRepository repository) => {
        vendors: () async => (await repository.getActiveVendors()).map(
              (list) => list
                  .map((v) => NamedLookup(id: v.id, name: v.name))
                  .toList(),
            ),
        categories: repository.getActiveCategories,
        purposes: repository.getActivePurposes,
      };
}

/// The Purchases list, with "Record Payment".
class PurchaseListCubit extends PagedListCubit<PurchaseModel, PurchaseFilters> {
  final PurchaseRepository repository;

  PurchaseListCubit(PurchaseRepository repository)
      : repository = repository,
        super(
          (page, filters) =>
              repository.getPurchases(page: page, filters: filters),
          const PurchaseFilters(),
        );

  /// Returns an error message, or null when the payment was recorded.
  Future<String?> recordPayment(
    PurchaseModel purchase,
    SpendPaymentRequest request,
  ) async {
    final result = await repository.addPayment(purchase.id, request);
    return result.fold(
      (failure) => failure.message,
      (updated) {
        if (!isClosed) {
          // Show the new status at once; the silent reload then brings
          // the account name ("via ...") the payment response leaves out.
          replaceWhere((p) => p.id == purchase.id, updated);
          load(silent: true);
        }
        return null;
      },
    );
  }
}

SpendOverviewCubit purchaseOverviewCubit(
  PurchaseRepository repository,
  LookupRepository lookupRepository,
) {
  return SpendOverviewCubit(
    statsLoader: repository.getStats,
    lookupLoaders: PurchaseLookups.loaders(repository),
    accountsLoader: lookupRepository.getAccounts,
  );
}

SpendFormCubit<PurchaseModel> purchaseFormCubit(
  PurchaseRepository repository,
  LookupRepository lookupRepository, {
  int? purchaseId,
}) {
  return SpendFormCubit<PurchaseModel>(
    loader: purchaseId == null ? null : () => repository.getPurchase(purchaseId),
    lookupLoaders: PurchaseLookups.loaders(repository),
    accountsLoader: lookupRepository.getAccounts,
  )..load();
}

/// Vendor Management list, with activate/deactivate.
class VendorListCubit extends PagedListCubit<VendorModel, String?> {
  final PurchaseRepository repository;

  VendorListCubit(PurchaseRepository repository)
      : repository = repository,
        super(
          (page, search) => repository.getVendors(page: page, search: search),
          null,
        );

  Future<void> toggleActive(VendorModel vendor) async {
    final active = !vendor.isActive;
    final result = await repository.setVendorActive(vendor.id, active);
    if (isClosed) return;
    result.fold(
      (failure) => showMessage(failure.message),
      (_) {
        replaceWhere((v) => v.id == vendor.id, vendor.copyWith(isActive: active));
        showMessage('Vendor ${active ? 'activated' : 'deactivated'}');
      },
    );
  }
}

EntityFormCubit<VendorModel> vendorFormCubit(
  PurchaseRepository repository, {
  int? vendorId,
}) {
  final cubit = EntityFormCubit<VendorModel>(
    loader: vendorId == null ? null : () => repository.getVendor(vendorId),
  );
  cubit.load();
  return cubit;
}

/// Helper for quick-add from the purchase form.
Future<Either<String, NamedLookup>> quickAddPurchaseLookup(
  SpendFormCubit<PurchaseModel> cubit,
  PurchaseRepository repository,
  String key,
  String name,
) {
  return cubit.quickAdd(key, () async {
    switch (key) {
      case PurchaseLookups.vendors:
        final result =
            await repository.createVendor(VendorRequest(name: name));
        return result.map((v) => NamedLookup(id: v.id, name: v.name));
      case PurchaseLookups.categories:
        return repository.createCategory(name);
      default:
        return repository.createPurpose(name);
    }
  });
}
