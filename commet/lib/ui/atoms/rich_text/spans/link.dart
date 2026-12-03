import 'package:commet/main.dart';
import 'package:commet/ui/atoms/link_hover_tooltip.dart';
import 'package:commet/utils/links/link_utils.dart';
import 'package:commet/utils/links/web_link_rel_stub.dart'
    if (dart.library.js_interop) 'package:commet/utils/links/web_link_rel_web.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:tiamat/config/style/theme_extensions.dart';
import 'package:url_launcher/link.dart';

class LinkSpan {
  static bool get _hasHoverTooltip =>
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.linux ||
          defaultTargetPlatform == TargetPlatform.windows ||
          defaultTargetPlatform == TargetPlatform.macOS);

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
          builder: (context, followLink) => Text(
            text,
            style: DefaultTextStyle.of(context).style.merge(linkStyle),
          ),
        ),
      );
    }

    final tooltipUri =
        _hasHoverTooltip && preferences.useNativeLinks.value ? uri : null;

    return TextSpan(
        text: text,
        style: linkStyle,
        mouseCursor: tooltipUri != null ? SystemMouseCursors.click : null,
        onEnter: tooltipUri != null
            ? (_) => LinkHoverTooltip.show(context, tooltipUri)
            : null,
        onExit: tooltipUri != null ? (_) => LinkHoverTooltip.hide() : null,
        recognizer: TapGestureRecognizer()
          ..onTap = () {
            LinkHoverTooltip.hide();
            if (destination != null) {
              LinkUtils.open(destination, clientId: clientId, context: context);
            }
          });
  }
}
