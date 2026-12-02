class GroupMember {
  final String uid;
  final String role; // 'admin' or 'member'
  final DateTime joinedAt;
  final bool isMuted;

  GroupMember({
    required this.uid,
    required this.role,
    required this.joinedAt,
    this.isMuted = false,
  });

  Map<String, dynamic> toMap() {
    return {
      'uid': uid,
      'role': role,
      'joinedAt': joinedAt.millisecondsSinceEpoch,
      'isMuted': isMuted,
    };
  }

  factory GroupMember.fromMap(Map<String, dynamic> map) {
    return GroupMember(
      uid: map['uid'] ?? '',
      role: map['role'] ?? 'member',
      joinedAt: DateTime.fromMillisecondsSinceEpoch(map['joinedAt'] ?? 0),
      isMuted: map['isMuted'] ?? false,
    );
  }
}

class GroupModel {
  final String id;
  final String name;
  final String groupPic;
  final String description;
  final String createdBy;
  final DateTime createdAt;
  final List<String> members; // List of UIDs for easy querying
  final List<GroupMember> memberDetails;
  final String lastMessage;
  final DateTime lastMessageTime;

  GroupModel({
    required this.id,
    required this.name,
    required this.groupPic,
    this.description = '',
    required this.createdBy,
    required this.createdAt,
    required this.members,
    required this.memberDetails,
    required this.lastMessage,
    required this.lastMessageTime,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'groupPic': groupPic,
      'description': description,
      'createdBy': createdBy,
      'createdAt': createdAt.millisecondsSinceEpoch,
      'members': members,
      'memberDetails': memberDetails.map((m) => m.toMap()).toList(),
      'lastMessage': lastMessage,
      'lastMessageTime': lastMessageTime.millisecondsSinceEpoch,
    };
  }

  factory GroupModel.fromMap(Map<String, dynamic> map) {
    return GroupModel(
      id: map['id'] ?? '',
      name: map['name'] ?? '',
      groupPic: map['groupPic'] ?? 'https://i.pravatar.cc/150?u=group',
      description: map['description'] ?? '',
      createdBy: map['createdBy'] ?? '',
      createdAt: DateTime.fromMillisecondsSinceEpoch(map['createdAt'] ?? 0),
      members: List<String>.from(map['members'] ?? []),
      memberDetails: (map['memberDetails'] as List? ?? [])
          .map((m) => GroupMember.fromMap(Map<String, dynamic>.from(m)))
          .toList(),
      lastMessage: map['lastMessage'] ?? '',
      lastMessageTime: DateTime.fromMillisecondsSinceEpoch(map['lastMessageTime'] ?? 0),
    );
  }
}
