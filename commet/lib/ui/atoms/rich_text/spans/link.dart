import 'package:commet/main.dart';
import 'package:commet/ui/atoms/link_actions_sheet.dart';
import 'package:commet/ui/atoms/link_hover_tooltip.dart';
import 'package:commet/utils/links/link_utils.dart';
import 'package:commet/utils/links/web_link_rel_stub.dart'
    if (dart.library.js_interop) 'package:commet/utils/links/web_link_rel_web.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:tiamat/config/style/theme_extensions.dart';
import 'package:url_launcher/link.dart';

class LinkSpan {
  static bool get _hasHoverTooltip =>
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.linux ||
          defaultTargetPlatform == TargetPlatform.windows ||
          defaultTargetPlatform == TargetPlatform.macOS);

  static bool get _isMobile =>
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS);

  static String _withoutTrailingSlash(String text) {
    var result = text.trim();
    while (result.endsWith("/")) {
      result = result.substring(0, result.length - 1);
    }
    return result;
  }

  /// Links which the browser can open by itself. Opening them natively skips
  /// the confirmation dialog, so it is only used when the warning is disabled.
  static bool _canUseNativeAnchor(Uri? uri) {
    return kIsWeb &&
        preferences.useNativeLinks.value &&
        preferences.disableLinkWarning.value &&
        uri != null &&
        (uri.scheme == "http" || uri.scheme == "https") &&
        uri.host != "matrix.to";
  }

  static InlineSpan create(String text,
      {required BuildContext context,
      required String clientId,
      destination,
      TextStyle? style}) {
    var color = Theme.of(context).extension<ExtraColors>()?.linkColor ??
        Theme.of(context).colorScheme.primary;

    final linkStyle = (style ?? const TextStyle())
        .copyWith(color: color, decorationColor: color);

    final uri = destination is Uri ? destination : null;

    if (_canUseNativeAnchor(uri)) {
      ensureNofollowOnLinks();

      return WidgetSpan(
        alignment: PlaceholderAlignment.baseline,
        baseline: TextBaseline.alphabetic,
        child: Link(
          uri: uri,
          target: LinkTarget.blank,
          // The browser only follows the anchor once the framework side reports
          // the tap too, which is what `followLink` does
          builder: (context, followLink) => MouseRegion(
            cursor: SystemMouseCursors.click,
            child: GestureDetector(
              onTap: followLink,
              child: Text(
                text,
                style: DefaultTextStyle.of(context).style.merge(linkStyle),
              ),
            ),
          ),
        ),
      );
    }

    final hoverable =
        _hasHoverTooltip && preferences.useNativeLinks.value && uri != null;

    // A tooltip would only repeat what the link already shows
    final tooltipUri = hoverable &&
            _withoutTrailingSlash(text) != _withoutTrailingSlash(uri.toString())
        ? uri
        : null;

    return TextSpan(
        text: text,
        style: linkStyle,
        mouseCursor: hoverable ? SystemMouseCursors.click : null,
        onEnter: tooltipUri != null
            ? (_) => LinkHoverTooltip.show(context, tooltipUri)
            : null,
        onExit: tooltipUri != null ? (_) => LinkHoverTooltip.hide() : null,
        recognizer: _LinkGestureRecognizer(
          onTap: () {
            LinkHoverTooltip.hide();
            if (destination != null) {
              LinkUtils.open(destination, clientId: clientId, context: context);
            }
          },
          onLongPress: _isMobile && uri != null
              ? () {
                  HapticFeedback.mediumImpact();
                  LinkActionsSheet.show(context, uri);
                }
              : null,
        ));
  }
}

/// Tap and long press in one recognizer.
///
/// A plain [TapGestureRecognizer] never claims a long press, so the long press
/// recognizer of the message around the link would win the gesture arena. This
/// one claims the gesture once the deadline passes, which is a little shorter
/// than the system long press timeout so it is decided first.
class _LinkGestureRecognizer extends PrimaryPointerGestureRecognizer {
  _LinkGestureRecognizer({required this.onTap, this.onLongPress})
      : super(
            deadline:
                onLongPress == null ? null : const Duration(milliseconds: 400));

  final VoidCallback onTap;
  final VoidCallback? onLongPress;

  bool _longPressed = false;

  @override
  String get debugDescription => 'link';

  @override
  void didExceedDeadline() {
    _longPressed = true;
    resolve(GestureDisposition.accepted);
    onLongPress?.call();
  }

  @override
  void handlePrimaryPointer(PointerEvent event) {
    if (event is PointerUpEvent && !_longPressed) {
      resolve(GestureDisposition.accepted);
      onTap();
    }
  }

  @override
  void didStopTrackingLastPointer(int pointer) {
    _longPressed = false;
    super.didStopTrackingLastPointer(pointer);
  }
}
