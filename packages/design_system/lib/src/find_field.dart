import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'tokens.dart';

/// The same word however it was typed: ا for أ, ه for ة, 5 for ٥, no marks.
String findKey(String text) {
  final out = StringBuffer();
  for (final rune in text.trim().toLowerCase().runes) {
    final c = switch (rune) {
      0x0623 || 0x0625 || 0x0622 || 0x0671 => 0x0627,
      0x0649 || 0x0626 => 0x064A,
      0x0629 => 0x0647,
      0x0624 => 0x0648,
      >= 0x0660 && <= 0x0669 => rune - 0x0660 + 0x30,
      _ => rune,
    };
    if (c == 0x0640 || c >= 0x064B && c <= 0x0652) continue;
    out.writeCharCode(c);
  }
  return out.toString();
}

/// How well something is found by [query], best first; null is not at all.
/// A code typed whole wins, then what begins with it, then a word that does.
int? findRank(String query, {required String name, List<String> codes = const [], String more = ''}) {
  final key = findKey(query);
  if (key.isEmpty) return null;
  final all = [for (final c in codes) findKey(c)], title = findKey(name);
  if (all.contains(key)) return 0;
  if (title.startsWith(key)) return 1;
  if (all.any((c) => c.startsWith(key))) return 2;
  if (title.split(' ').any((w) => w.startsWith(key))) return 3;
  final text = '$title ${all.join(' ')} ${findKey(more)}';
  return key.split(' ').every(text.contains) ? 4 : null;
}

typedef FindTile = ({String title, String detail, String trailing});

/// Finds one of many by typing: nothing is listed until the first letter, then
/// what matches appears under the field. Enter takes the first, the arrows move.
class FindField<T extends Object> extends StatefulWidget {
  const FindField(
      {super.key,
      required this.label,
      required this.items,
      required this.rank,
      required this.tile,
      required this.onPicked,
      required this.emptyLabel,
      this.text,
      this.focusNode,
      this.autofocus = false,
      this.icon = Icons.search,
      this.addLabel,
      this.onAdd});
  final String label, emptyLabel;
  final List<T> items;
  final int? Function(T item, String query) rank;
  final FindTile Function(T item) tile;
  final ValueChanged<T> onPicked;

  /// The name of what is chosen, kept in the field. Without it the field
  /// empties after every choice, ready for the next.
  final String? text;
  final FocusNode? focusNode;
  final bool autofocus;
  final IconData icon;

  /// Offers to add what was typed.
  final String Function(String typed)? addLabel;
  final ValueChanged<String>? onAdd;

  @override
  State<FindField<T>> createState() => _FindFieldState<T>();
}

class _FindFieldState<T extends Object> extends State<FindField<T>> {
  static const _most = 40;
  late final _text = TextEditingController(text: widget.text);
  late final _focus = widget.focusNode ?? FocusNode();
  final _overlay = OverlayPortalController();
  final _link = LayerLink();
  final _scroll = ScrollController();
  List<T> _found = const [];
  var _at = 0;
  var _query = '';

  @override
  void initState() {
    super.initState();
    _focus.addListener(_focused);
  }

  @override
  void didUpdateWidget(FindField<T> old) {
    super.didUpdateWidget(old);
    if (widget.text != old.text && !(_focus.hasFocus && _query.isNotEmpty)) _text.text = widget.text ?? '';
  }

  @override
  void dispose() {
    _focus.removeListener(_focused);
    if (widget.focusNode == null) _focus.dispose();
    _text.dispose();
    _scroll.dispose();
    super.dispose();
  }

  void _focused() {
    if (_focus.hasFocus) {
      // Typing replaces what was chosen before.
      _text.selection = TextSelection(baseOffset: 0, extentOffset: _text.text.length);
    } else {
      _close();
    }
  }

  void _close() {
    _query = '';
    _text.text = widget.text ?? '';
    if (_overlay.isShowing) _overlay.hide();
  }

  void _typed(String query) {
    final ranked = <(int, T)>[
      for (final item in widget.items)
        if (widget.rank(item, query) case final rank?) (rank, item)
    ];
    // Sorted by rank alone, keeping the order they came in.
    final found = [
      for (var rank = 0; rank <= 4; rank++)
        for (final (r, item) in ranked)
          if (r == rank) item
    ];
    setState(() {
      _query = query.trim();
      _found = found.take(_most).toList();
      _at = 0;
    });
    _query.isEmpty ? _overlay.hide() : _overlay.show();
  }

  void _pick(T item) {
    _query = '';
    if (_overlay.isShowing) _overlay.hide();
    _text.text = widget.text == null ? '' : widget.tile(item).title;
    widget.onPicked(item);
  }

  void _enter() {
    if (_query.isEmpty) return;
    if (_found.isNotEmpty) {
      _pick(_found[_at]);
    } else if (widget.onAdd != null) {
      _add();
    }
  }

  void _add() {
    final typed = _query;
    _close();
    widget.onAdd!(typed);
  }

  KeyEventResult _key(FocusNode node, KeyEvent event) {
    if (event is KeyUpEvent || !_overlay.isShowing) return KeyEventResult.ignored;
    if (event.logicalKey == LogicalKeyboardKey.escape) {
      setState(_close);
      return KeyEventResult.handled;
    }
    final step = event.logicalKey == LogicalKeyboardKey.arrowDown
        ? 1
        : event.logicalKey == LogicalKeyboardKey.arrowUp
            ? -1
            : 0;
    if (step == 0 || _found.isEmpty) return KeyEventResult.ignored;
    setState(() => _at = (_at + step).clamp(0, _found.length - 1));
    if (_scroll.hasClients) {
      final top = _at * _tall, view = _scroll.position.viewportDimension;
      if (top < _scroll.offset) _scroll.jumpTo(top);
      if (top + _tall > _scroll.offset + view) _scroll.jumpTo(top + _tall - view);
    }
    return KeyEventResult.handled;
  }

  static const _tall = 52.0;

  Widget _list(BuildContext context, double width) {
    final k = context.k;
    final add = widget.onAdd == null ? null : widget.addLabel!(_query);
    return Stack(children: [
      Positioned(
        left: 0,
        top: 0,
        width: width,
        child: CompositedTransformFollower(
          link: _link,
          showWhenUnlinked: false,
          targetAnchor: Alignment.bottomLeft,
          offset: const Offset(0, 4),
          child: TextFieldTapRegion(
            child: Material(
              color: k.surface,
              elevation: 8,
              shadowColor: Palette.ink.withOpacity(.35),
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(Radii.card), side: BorderSide(color: k.rule)),
              clipBehavior: Clip.antiAlias,
              child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                if (_found.isEmpty)
                  Padding(
                      padding: const EdgeInsets.all(Space.m),
                      child: Text(widget.emptyLabel, style: TextStyle(color: k.muted)))
                else
                  ConstrainedBox(
                    constraints: const BoxConstraints(maxHeight: _tall * 6.5),
                    child: ListView.builder(
                      controller: _scroll,
                      shrinkWrap: true,
                      padding: EdgeInsets.zero,
                      itemExtent: _tall,
                      itemCount: _found.length,
                      itemBuilder: (context, i) {
                        final tile = widget.tile(_found[i]);
                        return Semantics(
                          button: true,
                          selected: i == _at,
                          child: InkWell(
                            onTap: () => _pick(_found[i]),
                            child: Ink(
                              color: i == _at ? k.actionGround : null,
                              padding: const EdgeInsets.symmetric(horizontal: Space.m),
                              child: Row(children: [
                                Expanded(
                                  child: Column(
                                      mainAxisAlignment: MainAxisAlignment.center,
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(tile.title,
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: context.type.bodyMedium!
                                                .copyWith(fontWeight: FontWeight.w600, height: 1.35)),
                                        if (tile.detail.isNotEmpty)
                                          Text(tile.detail,
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: context.type.labelSmall),
                                      ]),
                                ),
                                const SizedBox(width: Space.m),
                                Text(tile.trailing, style: context.type.labelLarge),
                              ]),
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                if (add != null) ...[
                  const Divider(),
                  InkWell(
                    onTap: _add,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: Space.m, vertical: Space.sm),
                      child: Row(children: [
                        Icon(Icons.add, color: k.action),
                        const SizedBox(width: Space.s),
                        Expanded(
                            child: Text(add,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: context.type.labelLarge!.copyWith(color: k.action))),
                      ]),
                    ),
                  ),
                ],
              ]),
            ),
          ),
        ),
      ),
    ]);
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(
        builder: (context, box) => OverlayPortal(
          controller: _overlay,
          overlayChildBuilder: (context) => _list(context, box.maxWidth),
          child: CompositedTransformTarget(
            link: _link,
            child: Focus(
              onKeyEvent: _key,
              skipTraversal: true,
              canRequestFocus: false,
              child: TextField(
                controller: _text,
                focusNode: _focus,
                autofocus: widget.autofocus,
                textInputAction: TextInputAction.search,
                onChanged: _typed,
                onEditingComplete: () {},
                onSubmitted: (_) => _enter(),
                decoration: InputDecoration(
                    labelText: widget.label, prefixIcon: Icon(widget.icon, size: IconSize.normal)),
              ),
            ),
          ),
        ),
      );
}
