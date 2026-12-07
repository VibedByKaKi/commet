import 'package:commet/client/components/threads/thread_component.dart';
import 'package:commet/client/room.dart';
import 'package:commet/client/timeline_events/timeline_event.dart';
import 'package:commet/ui/molecules/timeline_events/timeline_event_view_single.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:tiamat/tiamat.dart' as tiamat;

class RoomThreadListWidget extends StatefulWidget {
  const RoomThreadListWidget(
      {required this.room, this.onThreadClicked, super.key});
  final Room room;
  final void Function(String threadRootEventId)? onThreadClicked;

  @override
  State<RoomThreadListWidget> createState() => _RoomThreadListWidgetState();
}

class _RoomThreadListWidgetState extends State<RoomThreadListWidget> {
  List<TimelineEvent>? threads;
  bool failed = false;

  String get noThreads => Intl.message("There are no threads in this room",
      desc:
          "Placeholder label in the thread list that is shown when the room has no threads",
      name: "noThreads");

  String get failedToLoadThreads => Intl.message("Failed to load threads",
      desc:
          "Placeholder label in the thread list that is shown when loading threads failed",
      name: "failedToLoadThreads");

  @override
  void initState() {
    super.initState();
    loadThreads();
  }

  @override
  Widget build(BuildContext context) {
    if (failed) {
      return tiamat.Tile(
          child: Center(child: tiamat.Text.label(failedToLoadThreads)));
    }

    if (threads == null) {
      return const tiamat.Tile(
          child: Center(child: CircularProgressIndicator()));
    }

    if (threads!.isEmpty) {
      return tiamat.Tile(child: Center(child: tiamat.Text.label(noThreads)));
    }

    return tiamat.Tile.low(
      child: ListView.builder(
        padding: EdgeInsets.zero,
        itemCount: threads!.length,
        itemBuilder: (context, index) {
          var data = threads![index];
          return Padding(
            padding: const EdgeInsets.fromLTRB(4, 2, 4, 2),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: Material(
                borderRadius: BorderRadius.circular(8),
                child: InkWell(
                  onTap: () => widget.onThreadClicked?.call(data.eventId),
                  child: Padding(
                    padding: const EdgeInsets.all(4.0),
                    child: IgnorePointer(
                      child: TimelineEventViewSingle(
                          room: widget.room, event: data),
                    ),
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Future<void> loadThreads() async {
    final comp = widget.room.client.getComponent<ThreadsComponent>();
    try {
      var result = await comp!.getThreadRoots(widget.room);
      if (!mounted) return;
      setState(() {
        threads = result;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        failed = true;
      });
    }
  }
}
