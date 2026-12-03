import 'package:flutter/material.dart';

/// Browser-like status bubble, shown in the bottom left corner of the window
/// while the pointer hovers a hyperlink.
class LinkHoverTooltip {
  static OverlayEntry? _entry;

  static void show(BuildContext context, Uri uri) {
    hide();

    final overlay = Overlay.maybeOf(context, rootOverlay: true);
    if (overlay == null) return;

    _entry = OverlayEntry(
      builder: (context) {
        final theme = Theme.of(context);

        return Positioned(
          left: 0,
          bottom: 0,
          child: IgnorePointer(
            child: ConstrainedBox(
              constraints: BoxConstraints(
                  maxWidth: MediaQuery.of(context).size.width * 0.6),
              child: Material(
                color: theme.colorScheme.surfaceContainerHighest,
                shape: RoundedRectangleBorder(
                  side: BorderSide(color: theme.colorScheme.outline),
                  borderRadius:
                      const BorderRadius.only(topRight: Radius.circular(6)),
                ),
                child: Padding(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  child: Text(
                    uri.toString(),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.bodySmall,
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );

    overlay.insert(_entry!);
  }

  static void hide() {
    _entry?.remove();
    _entry = null;
  }
}
