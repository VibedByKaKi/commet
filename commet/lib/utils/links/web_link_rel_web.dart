import 'dart:js_interop';

import 'package:web/web.dart' as web;

bool _started = false;

/// Flutter's web `Link` widget creates `<a target="_blank" rel="noreferrer noopener">`
/// elements and offers no way to change `rel`, so `nofollow` is added here.
void ensureNofollowOnLinks() {
  if (_started) return;
  _started = true;

  final observer = web.MutationObserver(
    ((JSArray<web.MutationRecord> records, web.MutationObserver _) {
      for (final record in records.toDart) {
        _fix(record.target);

        final added = record.addedNodes;
        for (var i = 0; i < added.length; i++) {
          _fix(added.item(i));
        }
      }
    }).toJS,
  );

  observer.observe(
    web.document,
    web.MutationObserverInit(
      childList: true,
      subtree: true,
      attributes: true,
      attributeFilter: ['target'.toJS].toJS,
    ),
  );
}

void _fix(web.Node? node) {
  if (node == null || node.nodeType != web.Node.ELEMENT_NODE) return;
  final element = node as web.Element;

  _addNofollow(element);

  final anchors = element.querySelectorAll('a[target="_blank"]');
  for (var i = 0; i < anchors.length; i++) {
    _addNofollow(anchors.item(i) as web.Element);
  }
}

void _addNofollow(web.Element element) {
  if (element.tagName.toLowerCase() != 'a') return;
  if (element.getAttribute('target') != '_blank') return;

  final rel = element.getAttribute('rel') ?? '';
  if (rel.split(' ').contains('nofollow')) return;

  element.setAttribute('rel', '$rel nofollow'.trim());
}
