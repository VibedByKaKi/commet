import 'package:commet/client/client.dart';
import 'package:commet/client/room_preview.dart';
import 'package:commet/client/space_child.dart';
import 'package:commet/ui/atoms/room_preview.dart';
import 'package:commet/utils/debounce.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:tiamat/tiamat.dart' as tiamat;

class JoinRoomView extends StatefulWidget {
  const JoinRoomView(this.client,
      {required this.asSpace,
      this.onPicked,
      this.initialRoomAddress,
      super.key});
  final Client client;
  final String? initialRoomAddress;
  final bool asSpace;
  final Function(SpaceChild<dynamic>)? onPicked;

  @override
  State<JoinRoomView> createState() => _JoinRoomViewState();
}

class _JoinRoomViewState extends State<JoinRoomView> {
  Debouncer searchDebouncer = Debouncer(delay: Duration(seconds: 2));

  RoomPreview? preview;
  String text = "";
  bool loading = false;
  bool joinLoading = false;
  bool canJoin = false;
  String? error;
  int searchId = 0;

  late TextEditingController controller;

  String get promptConfirmRoomJoin => Intl.message(
        "Join Room!",
        name: "promptConfirmRoomJoin",
        desc: "Label for a button which confirms the joining of a room",
      );

  String get promptRoomAddress => Intl.message(
        "Room Address",
        name: "promptRoomAddress",
        desc: "Short label to prompt for the input of a room address",
      );

  String get placeholderRoomAlias => Intl.message(
        "#awesome-room",
        name: "placeholderRoomAlias",
        desc: "Placeholder / Example for a room alias.",
      );

  String get errorInvalidAddress => Intl.message(
        "This is not a valid room address",
        name: "errorRoomPreviewInvalidAddress",
        desc: "Shown when the entered room address could not be understood",
      );

  String get errorNotFoundOrPrivate => Intl.message(
        "Room not found, or it is private and cannot be previewed. You can still try joining it if you were invited",
        name: "errorRoomPreviewNotFoundOrPrivate",
        desc:
            "Shown when the server has no preview for a room address, but joining might still work",
      );

  String get errorUnsupported => Intl.message(
        "Your homeserver does not support room previews. You can still try joining",
        name: "errorRoomPreviewUnsupported",
        desc: "Shown when the homeserver does not implement room previews",
      );

  String get errorForbidden => Intl.message(
        "The server does not allow previewing this room. You can still try joining",
        name: "errorRoomPreviewForbidden",
        desc: "Shown when the homeserver refuses to preview a room",
      );

  String get errorServerUnreachable => Intl.message(
        "Your homeserver could not reach the server hosting this room. You can still try joining",
        name: "errorRoomPreviewServerUnreachable",
        desc:
            "Shown when the homeserver failed to contact the server of the room",
      );

  String get errorRateLimited => Intl.message(
        "Too many requests, try again in a moment. You can still try joining",
        name: "errorRoomPreviewRateLimited",
        desc: "Shown when the homeserver rate limits room previews",
      );

  String get errorNetwork => Intl.message(
        "Could not reach your homeserver, check your connection. You can still try joining",
        name: "errorRoomPreviewNetwork",
        desc: "Shown when a room preview request fails due to the network",
      );

  String get errorNoPreviewData => Intl.message(
        "The server returned no information about this room",
        name: "errorRoomPreviewNoData",
        desc: "Shown when the homeserver responds to a preview without a room",
      );

  String messageForFailure(RoomPreviewException exception) {
    return switch (exception.failure) {
      RoomPreviewFailure.invalidAddress => errorInvalidAddress,
      RoomPreviewFailure.notFoundOrPrivate => errorNotFoundOrPrivate,
      RoomPreviewFailure.unsupported => errorUnsupported,
      RoomPreviewFailure.forbidden => errorForbidden,
      RoomPreviewFailure.serverUnreachable => errorServerUnreachable,
      RoomPreviewFailure.rateLimited => errorRateLimited,
      RoomPreviewFailure.network => errorNetwork,
      RoomPreviewFailure.unknown => exception.details,
    };
  }

  @override
  void initState() {
    controller = TextEditingController(text: widget.initialRoomAddress);
    if (widget.initialRoomAddress != null) {
      onTextChanged(widget.initialRoomAddress!);
    }
    super.initState();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: controller,
              decoration: InputDecoration(
                  label: Text(promptRoomAddress),
                  hint: tiamat.Text.labelLow(placeholderRoomAlias)),
              onChanged: (value) {
                onTextChanged(value);
              },
            ),
            Flexible(
              child: SizedBox(
                  height: 200,
                  child: loading
                      ? Center(child: CircularProgressIndicator())
                      : preview != null
                          ? Padding(
                              padding: const EdgeInsets.all(8.0),
                              child: RoomPreviewView(previewData: preview!),
                            )
                          : error != null
                              ? Padding(
                                  padding: const EdgeInsets.all(8.0),
                                  child: SingleChildScrollView(
                                      child: tiamat.Text.error(error!)),
                                )
                              : Container()),
            ),
          ],
        ),
        tiamat.Button(
          text: promptConfirmRoomJoin,
          isLoading: joinLoading,
          enabled: canJoin,
          onTap: () async {
            setState(() {
              joinLoading = true;
              error = null;
            });

            try {
              SpaceChild? result;
              if (preview?.type == RoomType.space) {
                result = SpaceChildSpace(await widget.client.joinSpace(text));
              } else {
                result = SpaceChildRoom(await widget.client.joinRoom(text));
              }

              widget.onPicked?.call(result);
            } catch (exception) {
              if (!mounted) return;
              setState(() {
                joinLoading = false;
                error = exception.toString();
              });
            }
          },
        )
      ],
    );
  }

  void onTextChanged(String value) {
    text = value;
    final id = ++searchId;

    if (value.isEmpty) {
      setState(() {
        preview = null;
        loading = false;
        canJoin = false;
        error = null;
      });
      searchDebouncer.cancel();
      return;
    }

    setState(() {
      preview = null;
      loading = true;
      canJoin = false;
      error = null;
    });

    searchDebouncer.run(() async {
      RoomPreview? result;
      String? message;
      bool joinable = false;

      try {
        result = await widget.client.getRoomPreview(value);
        joinable = result != null;
        if (result == null) message = errorNoPreviewData;
      } on RoomPreviewException catch (exception) {
        message = messageForFailure(exception);
        joinable = exception.canTryJoining;
      } catch (exception) {
        message = exception.toString();
      }

      // a newer address was typed while this request was running
      if (!mounted || id != searchId) return;

      setState(() {
        preview = result;
        loading = false;
        canJoin = joinable;
        error = message;
      });
    });
  }
}
