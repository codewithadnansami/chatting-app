import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../models/request_model.dart';

class RequestService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final currentUser = FirebaseAuth.instance.currentUser;

  Future<void> sendRequest(String receiverId) async {
    if (currentUser == null) return;
    
    // Sort to ensure the ID is always unique between two users regardless of who sends it
    final requestId = [currentUser!.uid, receiverId]..sort();
    final docId = requestId.join('_');

    final request = RequestModel(
      id: docId,
      senderId: currentUser!.uid,
      receiverId: receiverId,
      status: RequestStatus.pending,
      timestamp: DateTime.now(),
    );

    // Save to Firestore using .name to store as string "pending"
    await _firestore.collection('requests').doc(docId).set(request.toMap());
  }

  Future<void> acceptRequest(String requestId) async {
    await _firestore.collection('requests').doc(requestId).update({
      'status': RequestStatus.accepted.name, // saves as "accepted"
    });
  }

  Future<void> rejectRequest(String requestId) async {
    await _firestore.collection('requests').doc(requestId).update({
      'status': RequestStatus.rejected.name, // saves as "rejected"
    });
  }

  Stream<RequestStatus?> getRequestStatus(String otherUserId) {
    if (currentUser == null) return Stream.value(null);
    
    final requestId = [currentUser!.uid, otherUserId]..sort();
    final docId = requestId.join('_');

    return _firestore.collection('requests').doc(docId).snapshots().map((doc) {
      if (doc.exists) {
        final statusStr = doc.get('status');
        try {
          return RequestStatus.values.firstWhere((e) => e.name == statusStr);
        } catch (_) {
          return RequestStatus.pending;
        }
      }
      return null;
    });
  }

  Stream<List<Map<String, dynamic>>> getIncomingRequests() {
    if (currentUser == null) return Stream.value([]);
    
    return _firestore
        .collection('requests')
        .where('receiverId', isEqualTo: currentUser!.uid)
        .where('status', isEqualTo: RequestStatus.pending.name)
        .snapshots()
        .map((snapshot) {
      return snapshot.docs.map((doc) => doc.data()).toList();
    });
  }
}
