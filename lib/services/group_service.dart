import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../models/group_model.dart';

class GroupService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final currentUser = FirebaseAuth.instance.currentUser;

  Future<void> createGroup(String name, String description, String groupPic, List<String> members) async {
    final groupRef = _firestore.collection('groups').doc();
    
    List<GroupMember> memberDetails = [];
    List<String> memberUids = [];

    // Add creator as Admin
    memberDetails.add(GroupMember(uid: currentUser!.uid, role: 'admin', joinedAt: DateTime.now()));
    memberUids.add(currentUser!.uid);

    // Add other members
    for (var uid in members) {
      memberDetails.add(GroupMember(uid: uid, role: 'member', joinedAt: DateTime.now()));
      memberUids.add(uid);
    }

    final group = GroupModel(
      id: groupRef.id,
      name: name,
      description: description,
      groupPic: groupPic,
      createdBy: currentUser!.uid,
      createdAt: DateTime.now(),
      members: memberUids,
      memberDetails: memberDetails,
      lastMessage: 'Group created',
      lastMessageTime: DateTime.now(),
    );

    await groupRef.set(group.toMap());
  }

  Future<void> updateGroupMember(String groupId, String memberUid, String newRole) async {
    final doc = await _firestore.collection('groups').doc(groupId).get();
    final group = GroupModel.fromMap(doc.data()!);
    
    final updatedDetails = group.memberDetails.map((m) {
      if (m.uid == memberUid) {
        return GroupMember(uid: m.uid, role: newRole, joinedAt: m.joinedAt, isMuted: m.isMuted);
      }
      return m;
    }).toList();

    await _firestore.collection('groups').doc(groupId).update({
      'memberDetails': updatedDetails.map((m) => m.toMap()).toList(),
    });
  }

  Future<void> removeMember(String groupId, String memberUid) async {
    final doc = await _firestore.collection('groups').doc(groupId).get();
    final group = GroupModel.fromMap(doc.data()!);
    
    final updatedUids = group.members.where((id) => id != memberUid).toList();
    final updatedDetails = group.memberDetails.where((m) => m.uid != memberUid).toList();

    await _firestore.collection('groups').doc(groupId).update({
      'members': updatedUids,
      'memberDetails': updatedDetails.map((m) => m.toMap()).toList(),
    });
  }

  Future<void> deleteGroup(String groupId) async {
    // 1. Delete all messages in the group
    final messages = await _firestore.collection('groups').doc(groupId).collection('messages').get();
    final batch = _firestore.batch();
    for (var doc in messages.docs) {
      batch.delete(doc.reference);
    }
    
    // 2. Delete the group document itself
    batch.delete(_firestore.collection('groups').doc(groupId));
    
    await batch.commit();
  }

  Future<void> leaveGroup(String groupId) async {
    await removeMember(groupId, currentUser!.uid);
  }

  Future<void> sendGroupMessage(String groupId, Map<String, dynamic> messageData) async {
    await _firestore
        .collection('groups')
        .doc(groupId)
        .collection('messages')
        .add(messageData);

    await _firestore.collection('groups').doc(groupId).update({
      'lastMessage': messageData['content'] ?? '📷 Image',
      'lastMessageTime': messageData['timestamp'],
    });
  }
}
