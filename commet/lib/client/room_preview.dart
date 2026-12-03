import 'package:commet/client/client.dart';
import 'package:flutter/material.dart';

enum RoomPreviewType { room, space, inaccessible }

enum RoomPreviewFailure {
  /// The address could not be parsed, joining it cannot work
  invalidAddress,

  /// The server does not know the room, or refuses to preview it. Joining may
  /// still work, for example when the user has an invite
  notFoundOrPrivate,

  /// The server does not implement room previews
  unsupported,

  /// The server refused to preview the room
  forbidden,

  /// The server could not reach the room's server
  serverUnreachable,

  /// The server asked us to slow down
  rateLimited,

  /// The request never reached the server
  network,

  /// None of the above, [RoomPreviewException.details] has the raw error
  unknown,
}

class RoomPreviewException implements Exception {
  final RoomPreviewFailure failure;
  final String details;

  const RoomPreviewException(this.failure, this.details);

  /// Whether it still makes sense to try joining after this failure
  bool get canTryJoining => switch (failure) {
        RoomPreviewFailure.invalidAddress => false,
        RoomPreviewFailure.unknown => false,
        _ => true,
      };

  @override
  String toString() => details;
}

abstract class RoomPreview {
  String get roomId;
  ImageProvider? get avatar;
  String get displayName;
  String? get topic;
  Color get color;
  RoomType? get type;
  int? get numMembers;
  RoomVisibility? get visibility;
}

class GenericRoomPreview implements RoomPreview {
  @override
  String roomId;

  @override
  ImageProvider? avatar;

  @override
  String displayName;

  @override
  String? topic;

  int? numMembers;

  RoomType? type;

  @override
  GenericRoomPreview(this.roomId,
      {this.avatar,
      required this.displayName,
      required this.type,
      this.numMembers,
      this.visibility,
      this.topic});

  @override
  Color get color => Colors.grey;

  @override
  RoomVisibility? visibility;
}
