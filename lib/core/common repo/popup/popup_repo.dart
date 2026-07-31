import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sadhana_cart/core/common%20model/popup/popup_model.dart';

final popupRepoProvider = Provider<PopupRepo>((ref) {
  return PopupRepo(firestore: FirebaseFirestore.instance);
});

class PopupRepo {
  final FirebaseFirestore _firestore;

  PopupRepo({required FirebaseFirestore firestore}) : _firestore = firestore;

  Future<List<PopupModel>> getActivePopups() async {
    try {
      final snapshot = await _firestore
          .collection('popups')
          .where('isActive', isEqualTo: true)
          .get();

      return snapshot.docs
          .map((doc) => PopupModel.fromDocument(doc))
          .toList();
    } catch (e) {
      print('Error fetching popups: $e');
      return [];
    }
  }
}
