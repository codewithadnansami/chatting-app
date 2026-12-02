import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../models/call_model.dart';

class CallService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final currentUser = FirebaseAuth.instance.currentUser;

  Future<void> makeCall(String receiverId, CallType type) async {
    final call = CallModel(
      id: '', // Will be set by Firestore
      callerId: currentUser!.uid,
      receiverId: receiverId,
      type: type,
      status: CallStatus.dialling,
      timestamp: DateTime.now(),
    );

    final callData = call.toMap();
    callData['participants'] = [currentUser!.uid, receiverId];

    final callDoc = await _firestore.collection('calls').add(callData);
    await callDoc.update({'id': callDoc.id});
  }

  Stream<QuerySnapshot> getCallHistory() {
    return _firestore
        .collection('calls')
        .where('participants', arrayContains: currentUser!.uid)
        .orderBy('timestamp', descending: true)
        .snapshots();
  }
}
