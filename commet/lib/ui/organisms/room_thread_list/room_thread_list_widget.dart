import 'package:commet/client/components/threads/thread_component.dart';
import 'package:commet/client/room.dart';
import 'package:commet/client/timeline_events/timeline_event.dart';
import 'package:commet/ui/molecules/timeline_events/timeline_event_view_single.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:tiamat/tiamat.dart' as tiamat;

/// Keeps the loaded threads and scroll position of a [RoomThreadListWidget]
/// alive while it is not on screen, for example while a thread is open.
class RoomThreadListCache {
  String? roomId;
  List<TimelineEvent>? threads;
  double scrollOffset = 0;

  void resetFor(Room room) {
    if (roomId == room.identifier) return;
    roomId = room.identifier;
    threads = null;
    scrollOffset = 0;
  }
}

class RoomThreadListWidget extends StatefulWidget {
  const RoomThreadListWidget(
      {required this.room, this.cache, this.onThreadClicked, super.key});
  final Room room;
  final RoomThreadListCache? cache;
  final void Function(String threadRootEventId)? onThreadClicked;

  @override
  State<RoomThreadListWidget> createState() => _RoomThreadListWidgetState();
}

class _RoomThreadListWidgetState extends State<RoomThreadListWidget> {
  List<TimelineEvent>? threads;
  bool failed = false;
  late final RoomThreadListCache cache;
  late final ScrollController scrollController;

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
    cache = widget.cache ?? RoomThreadListCache();
    cache.resetFor(widget.room);
    threads = cache.threads;
    scrollController =
        ScrollController(initialScrollOffset: cache.scrollOffset);
    scrollController.addListener(() {
      cache.scrollOffset = scrollController.offset;
    });
    loadThreads();
  }

  @override
  void dispose() {
    scrollController.dispose();
    super.dispose();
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
        controller: scrollController,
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
      cache.threads = result;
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
