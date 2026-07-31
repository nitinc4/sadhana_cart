import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sadhana_cart/core/common%20model/popup/popup_model.dart';
import 'package:sadhana_cart/core/common%20repo/popup/popup_repo.dart';

final popupNotifierProvider =
    StateNotifierProvider<PopupNotifier, AsyncValue<List<PopupModel>>>((ref) {
  final repo = ref.watch(popupRepoProvider);
  return PopupNotifier(repo);
});

class PopupNotifier extends StateNotifier<AsyncValue<List<PopupModel>>> {
  final PopupRepo _repo;
  final Set<String> _shownPopupIds = {};

  PopupNotifier(this._repo) : super(const AsyncValue.loading()) {
    fetchPopups();
  }

  Future<void> fetchPopups() async {
    state = const AsyncValue.loading();
    try {
      final popups = await _repo.getActivePopups();
      
      final now = DateTime.now();
      
      final validPopups = popups.where((popup) {
        // Filter by date validity
        if (popup.startDate != null && now.isBefore(popup.startDate!)) {
          return false;
        }
        if (popup.endDate != null && now.isAfter(popup.endDate!)) {
          return false;
        }
        return true;
      }).toList();

      state = AsyncValue.data(validPopups);
    } catch (e, stack) {
      state = AsyncValue.error(e, stack);
    }
  }

  /// Returns the next popup that should be shown for the current session, if any.
  PopupModel? getNextPopupToShow() {
    final popups = state.value;
    if (popups == null || popups.isEmpty) return null;

    for (final popup in popups) {
      if (popup.frequency == 'session' && _shownPopupIds.contains(popup.id)) {
        continue;
      }
      return popup;
    }
    return null;
  }

  void markPopupAsShown(String id) {
    _shownPopupIds.add(id);
  }
}
