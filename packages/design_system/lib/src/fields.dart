import 'package:flutter/material.dart';

import 'find_field.dart' show findKey;
import 'tokens.dart';

/// Filters as the person types; the cross empties it.
class SearchField extends StatefulWidget {
  const SearchField(
      {super.key, required this.label, required this.onChanged, this.controller, this.clearTooltip, this.autofocus = false});
  final String label;
  final ValueChanged<String> onChanged;
  final TextEditingController? controller;
  final String? clearTooltip;
  final bool autofocus;

  @override
  State<SearchField> createState() => _SearchFieldState();
}

class _SearchFieldState extends State<SearchField> {
  late final _controller = widget.controller ?? TextEditingController();

  @override
  void dispose() {
    if (widget.controller == null) _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => TextField(
        controller: _controller,
        autofocus: widget.autofocus,
        textInputAction: TextInputAction.search,
        onChanged: widget.onChanged,
        decoration: InputDecoration(
          labelText: widget.label,
          floatingLabelBehavior: FloatingLabelBehavior.never,
          prefixIcon: const Icon(Icons.search, size: IconSize.normal),
          suffixIcon: ValueListenableBuilder(
            valueListenable: _controller,
            builder: (context, value, _) => value.text.isEmpty
                ? const SizedBox.shrink()
                : IconButton(
                    tooltip: widget.clearTooltip ?? MaterialLocalizations.of(context).deleteButtonTooltip,
                    icon: const Icon(Icons.close, size: IconSize.normal),
                    onPressed: () {
                      _controller.clear();
                      widget.onChanged('');
                    }),
          ),
        ),
      );
}

/// A secret, hidden until its owner asks to see it.
class PasswordField extends StatefulWidget {
  const PasswordField(
      {super.key,
      required this.controller,
      required this.label,
      required this.showTooltip,
      required this.hideTooltip,
      this.helper,
      this.onChanged,
      this.onSubmitted,
      this.autofocus = false,
      this.textInputAction});
  final TextEditingController controller;
  final String label, showTooltip, hideTooltip;
  final String? helper;
  final ValueChanged<String>? onChanged, onSubmitted;
  final bool autofocus;
  final TextInputAction? textInputAction;

  @override
  State<PasswordField> createState() => _PasswordFieldState();
}

class _PasswordFieldState extends State<PasswordField> {
  var _hidden = true;

  @override
  Widget build(BuildContext context) => TextField(
        controller: widget.controller,
        obscureText: _hidden,
        autocorrect: false,
        enableSuggestions: false,
        autofocus: widget.autofocus,
        textInputAction: widget.textInputAction,
        onChanged: widget.onChanged,
        onSubmitted: widget.onSubmitted,
        decoration: InputDecoration(
          labelText: widget.label,
          helperText: widget.helper,
          suffixIcon: ExcludeFocusTraversal(
            child: IconButton(
                tooltip: _hidden ? widget.showTooltip : widget.hideTooltip,
                icon: Icon(_hidden ? Icons.visibility_outlined : Icons.visibility_off_outlined,
                    size: IconSize.normal),
                onPressed: () => setState(() => _hidden = !_hidden)),
          ),
        ),
      );
}

/// Chooses one of [options]. A short list drops down; a long one opens with a
/// search box, since nobody finds one customer among two hundred by scrolling.
class Picker<T> extends StatefulWidget {
  const Picker(
      {super.key,
      required this.label,
      required this.value,
      required this.options,
      required this.onChanged,
      required this.searchLabel,
      required this.emptyLabel,
      this.noneLabel});
  final String label;
  final T? value;
  final Map<T, String> options;
  final ValueChanged<T?>? onChanged;
  final String searchLabel, emptyLabel;

  /// Shown as the empty choice, when choosing nothing is allowed.
  final String? noneLabel;

  static const _dropdownLimit = 8;

  @override
  State<Picker<T>> createState() => _PickerState<T>();
}

class _PickerState<T> extends State<Picker<T>> {
  // Kept here too, so a form may note the choice without rebuilding.
  late T? _value = widget.value;

  @override
  void didUpdateWidget(Picker<T> old) {
    super.didUpdateWidget(old);
    _value = widget.value;
  }

  void _choose(T? value) {
    setState(() => _value = value);
    widget.onChanged!(value);
  }

  @override
  Widget build(BuildContext context) {
    final Picker(:label, :options, :noneLabel, :searchLabel, :emptyLabel) = widget;
    final value = _value;
    final enabled = widget.onChanged != null;
    if (options.length <= Picker._dropdownLimit) {
      return DropdownButtonFormField<T>(
        key: ValueKey((value, options.length)),
        value: options.containsKey(value) ? value : null,
        isExpanded: true,
        style: context.type.bodyLarge,
        borderRadius: BorderRadius.circular(Radii.card),
        decoration: InputDecoration(labelText: label),
        items: [
          if (noneLabel != null) DropdownMenuItem<T>(child: Text(noneLabel)),
          for (final MapEntry(key: key, value: text) in options.entries)
            DropdownMenuItem(value: key, child: Text(text, overflow: TextOverflow.ellipsis)),
        ],
        onChanged: enabled ? _choose : null,
      );
    }
    final text = options[value] ?? noneLabel;
    return Semantics(
      button: true,
      child: InkWell(
        borderRadius: BorderRadius.circular(Radii.input),
        onTap: !enabled
            ? null
            : () async {
                final picked = await showDialog<(T?,)>(
                    context: context,
                    builder: (_) => _PickerDialog<T>(
                        title: label,
                        value: value,
                        options: options,
                        searchLabel: searchLabel,
                        emptyLabel: emptyLabel,
                        noneLabel: noneLabel));
                if (picked != null) _choose(picked.$1);
              },
        child: InputDecorator(
          isEmpty: text == null,
          decoration: InputDecoration(labelText: label, suffixIcon: const Icon(Icons.unfold_more)),
          child: text == null ? null : Text(text, maxLines: 1, overflow: TextOverflow.ellipsis, style: context.type.bodyLarge),
        ),
      ),
    );
  }
}

class _PickerDialog<T> extends StatefulWidget {
  const _PickerDialog(
      {required this.title,
      required this.value,
      required this.options,
      required this.searchLabel,
      required this.emptyLabel,
      required this.noneLabel});
  final String title, searchLabel, emptyLabel;
  final T? value;
  final Map<T, String> options;
  final String? noneLabel;

  @override
  State<_PickerDialog<T>> createState() => _PickerDialogState<T>();
}

class _PickerDialogState<T> extends State<_PickerDialog<T>> {
  var _query = '';

  @override
  Widget build(BuildContext context) {
    final words = findKey(_query).split(' ').where((w) => w.isNotEmpty);
    final matches = [
      for (final option in widget.options.entries)
        if (words.every(findKey(option.value).contains)) option
    ];
    final none = widget.noneLabel != null && _query.isEmpty;
    return Dialog(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 460, maxHeight: 560),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Padding(
            padding: const EdgeInsets.all(Space.m),
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Text(widget.title, style: context.type.titleMedium),
              const SizedBox(height: Space.sm),
              SearchField(
                  label: widget.searchLabel, autofocus: true, onChanged: (v) => setState(() => _query = v)),
            ]),
          ),
          const Divider(),
          Expanded(
            child: matches.isEmpty
                ? Center(child: Text(widget.emptyLabel, style: TextStyle(color: context.k.muted)))
                : ListView.builder(
                    itemCount: matches.length + (none ? 1 : 0),
                    itemBuilder: (context, i) {
                      final option = none && i == 0 ? null : matches[i - (none ? 1 : 0)];
                      final chosen = option?.key == widget.value;
                      return ListTile(
                          selected: chosen,
                          title: Text(option?.value ?? widget.noneLabel!),
                          trailing: chosen ? const Icon(Icons.check) : null,
                          onTap: () => Navigator.pop(context, (option?.key,)));
                    }),
          ),
        ]),
      ),
    );
  }
}

/// Two to five views of the same thing, side by side.
class Segments<T extends Object> extends StatelessWidget {
  const Segments({super.key, required this.value, required this.options, required this.onChanged});
  final T value;
  final Map<T, String> options;
  final ValueChanged<T> onChanged;

  @override
  Widget build(BuildContext context) => Wrap(spacing: Space.s, runSpacing: Space.s, children: [
        for (final MapEntry(key: key, value: text) in options.entries)
          ChoiceChip(label: Text(text), selected: key == value, onSelected: (_) => onChanged(key)),
      ]);
}
