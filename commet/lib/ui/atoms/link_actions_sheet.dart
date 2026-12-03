import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:share_plus/share_plus.dart';
import 'package:tiamat/config/style/theme_extensions.dart';
import 'package:url_launcher/url_launcher.dart';

/// Bottom sheet shown when long pressing a link on mobile, listing the full
/// address and what can be done with it.
class LinkActionsSheet {
  static String get labelCopyLink => Intl.message("Copy Link",
      name: "labelCopyLink",
      desc: "Label for an action which copies a link to the clipboard");

  static String get labelOpenInBrowser => Intl.message("Open in Browser",
      name: "labelOpenInBrowser",
      desc: "Label for an action which opens a link in the web browser");

  static String get labelShareLink => Intl.message("Share",
      name: "labelShareLink",
      desc: "Label for an action which shares a link with another app");

  static Future<void> show(BuildContext context, Uri uri) {
    return showModalBottomSheet(
      context: context,
      showDragHandle: true,
      builder: (sheetContext) {
        final color =
            Theme.of(sheetContext).extension<ExtraColors>()?.linkColor ??
                Theme.of(sheetContext).colorScheme.primary;

        return SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                child: Text(
                  uri.toString(),
                  style: Theme.of(sheetContext).textTheme.bodyLarge?.copyWith(
                      color: color,
                      decoration: TextDecoration.underline,
                      decorationColor: color),
                ),
              ),
              const Divider(height: 1),
              ListTile(
                leading: const Icon(Icons.copy),
                title: Text(labelCopyLink),
                onTap: () {
                  Clipboard.setData(ClipboardData(text: uri.toString()));
                  Navigator.of(sheetContext).pop();
                },
              ),
              ListTile(
                leading: const Icon(Icons.open_in_new),
                title: Text(labelOpenInBrowser),
                onTap: () {
                  Navigator.of(sheetContext).pop();
                  launchUrl(uri, mode: LaunchMode.externalApplication);
                },
              ),
              ListTile(
                leading: const Icon(Icons.share),
                title: Text(labelShareLink),
                onTap: () {
                  Navigator.of(sheetContext).pop();
                  SharePlus.instance.share(ShareParams(text: uri.toString()));
                },
              ),
            ],
          ),
        );
      },
    );
  }
}
