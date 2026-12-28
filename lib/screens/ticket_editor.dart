import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../l10n.dart';
import '../models/models.dart';
import '../models/stats.dart';
import '../state/app_data.dart';
import '../state/flight_timer.dart';
import '../state/settings.dart';
import '../theme.dart';
import '../widgets/common.dart';

Future<void> openTicketEditor(BuildContext context, {Task? task}) =>
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => TicketEditor(task: task)),
    );

/// Creates a task, or edits and deletes an existing one.
class TicketEditor extends StatefulWidget {
  final Task? task;
  const TicketEditor({super.key, this.task});
  @override
  State<TicketEditor> createState() => _TicketEditorState();
}

class _TicketEditorState extends State<TicketEditor> {
  final _form = GlobalKey<FormState>();
  late final _title = TextEditingController(text: widget.task?.title);
  late String? _subject = widget.task?.subject;
  late DateTime? _due = widget.task?.due;
  late Priority _priority = widget.task?.priority ?? Priority.business;
  late int _estimate = widget.task?.estimate ?? 2;
  bool _noSubject = false;

  @override
  void dispose() {
    _title.dispose();
    super.dispose();
  }

  void _save({bool? done}) {
    final ok = _form.currentState!.validate();
    setState(() => _noSubject = _subject == null);
    if (!ok || _subject == null) return;
    final data = context.read<AppData>(), old = widget.task;
    data.saveTask(
      Task(
        id: old?.id ?? data.newId(),
        title: _title.text.trim(),
        subject: _subject!,
        due: _due,
        priority: _priority,
        estimate: _estimate,
        done: done ?? old?.done ?? false,
        createdAt: old?.createdAt ?? data.now(),
      ),
    );
    Navigator.pop(context);
  }

  Future<void> _delete() async {
    final data = context.read<AppData>(), nav = Navigator.of(context);
    if (await confirm(
      context,
      context.sNow('deleteTask'),
      body: context.sNow('deleteTaskBody'),
      yes: context.sNow('delete'),
    )) {
      data.deleteTask(widget.task!);
      nav.pop();
    }
  }

  Future<void> _pickDate() async {
    final today = dayOf(context.read<AppData>().now());
    final picked = await showDatePicker(
      context: context,
      initialDate: _due ?? today,
      firstDate: _due != null && _due!.isBefore(today) ? _due! : today,
      lastDate: DateTime(today.year + 2, 12, 31),
    );
    if (picked != null) setState(() => _due = picked);
  }

  Future<void> _addSubject() async {
    final name = await askText(
      context,
      title: context.sNow('addSubject'),
      label: context.sNow('subjectName'),
      yes: context.sNow('save'),
      maxLength: 24,
    );
    if (name == null || !mounted) return;
    context.read<AppData>().addSubject(name);
    setState(() {
      _subject = name;
      _noSubject = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors, old = widget.task;
    final focus = context.watch<Settings>().focus;
    final subjects = {...context.watch<AppData>().subjects, ?_subject};
    final flying =
        old != null &&
        context.watch<FlightTimer>().taskId == old.id &&
        context.watch<FlightTimer>().active;
    Widget label(String key) => Padding(
      padding: const EdgeInsets.only(top: 18, bottom: 8),
      child: Text(
        context.s(key),
        style: context.type.bodyMedium!.copyWith(fontWeight: FontWeight.w600),
      ),
    );
    ButtonStyle chip(bool on) => FilledButton.styleFrom(
      backgroundColor: on ? c.text : c.card,
      foregroundColor: on ? c.page : c.text,
      minimumSize: const Size(48, 48),
      padding: const EdgeInsets.symmetric(horizontal: 14),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      textStyle: const TextStyle(
        fontFamily: 'AlbertSans',
        fontSize: 15,
        fontWeight: FontWeight.w600,
      ),
    );

    return Scaffold(
      body: SafeArea(
        child: Form(
          key: _form,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(24, 10, 24, 24),
            children: [
              PageTitle(
                context.s(old == null ? 'newTicket' : 'editTicket'),
                action: old == null || flying
                    ? null
                    : IconButton(
                        onPressed: _delete,
                        tooltip: context.s('delete'),
                        icon: const Icon(Icons.delete_outline),
                      ),
              ),
              const SizedBox(height: 8),
              ClipRRect(
                borderRadius: BorderRadius.circular(16),
                child: ExcludeSemantics(
                  child: AspectRatio(
                    aspectRatio: 3,
                    child: Image.asset(
                      context.art('dps_w'),
                      fit: BoxFit.cover,
                      alignment: const Alignment(0, -.1),
                    ),
                  ),
                ),
              ),
              label('task'),
              TextFormField(
                controller: _title,
                maxLength: 60,
                textCapitalization: TextCapitalization.sentences,
                decoration: const InputDecoration(counterText: ''),
                validator: (v) =>
                    v!.trim().isEmpty ? context.sNow('needTask') : null,
              ),
              label('subject'),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final s in subjects)
                    Semantics(
                      selected: s == _subject,
                      child: FilledButton(
                        style: chip(s == _subject),
                        onPressed: () => setState(() {
                          _subject = s;
                          _noSubject = false;
                        }),
                        child: Text(s),
                      ),
                    ),
                  FilledButton.icon(
                    style: chip(false),
                    onPressed: _addSubject,
                    icon: const Icon(Icons.add, size: 20),
                    label: Text(context.s('addSubject')),
                  ),
                ],
              ),
              if (_noSubject)
                Padding(
                  padding: const EdgeInsets.only(top: 6, left: 14),
                  child: Text(
                    context.s('needSubject'),
                    style: TextStyle(
                      fontSize: 12.5,
                      color: Theme.of(context).colorScheme.error,
                    ),
                  ),
                ),
              label('dueDate'),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: _pickDate,
                      style: OutlinedButton.styleFrom(
                        backgroundColor: c.card,
                        foregroundColor: c.text,
                        alignment: Alignment.centerLeft,
                        minimumSize: const Size(48, 54),
                        side: BorderSide(color: c.dash, width: 1.5),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        textStyle: const TextStyle(
                          fontFamily: 'AlbertSans',
                          fontSize: 16,
                        ),
                      ),
                      icon: const Icon(Icons.calendar_today_outlined, size: 20),
                      label: Text(
                        _due == null
                            ? context.s('chooseDate')
                            : context.date(_due!, 'EEE d MMM y'),
                      ),
                    ),
                  ),
                  if (_due != null)
                    TextButton(
                      onPressed: () => setState(() => _due = null),
                      child: Text(context.s('clear')),
                    ),
                ],
              ),
              label('priority'),
              Row(
                children: [
                  for (final (i, (word, plain)) in const [
                    ('economy', 'low'),
                    ('business', 'medium'),
                    ('first', 'high'),
                  ].indexed) ...[
                    if (i > 0) const SizedBox(width: 8),
                    Expanded(
                      child: Semantics(
                        selected: _priority.index == i,
                        child: FilledButton(
                          style: chip(_priority.index == i).copyWith(
                            padding: const WidgetStatePropertyAll(
                              EdgeInsets.symmetric(horizontal: 4),
                            ),
                          ),
                          onPressed: () =>
                              setState(() => _priority = Priority.values[i]),
                          child: FittedBox(
                            child: TwoWords(context.s(word), context.s(plain)),
                          ),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
              const SizedBox(height: 18),
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          context.s('estimate'),
                          style: context.type.bodyMedium!.copyWith(
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        Text(
                          context.s('estimateBody', {
                            'n': '$_estimate',
                            'm': '$focus',
                          }),
                          style: context.type.bodySmall,
                        ),
                      ],
                    ),
                  ),
                  Stepper2(
                    value: _estimate,
                    min: 1,
                    max: 20,
                    onChanged: (v) => setState(() => _estimate = v),
                  ),
                ],
              ),
              const SizedBox(height: 28),
              FilledButton(
                onPressed: _save,
                child: old == null
                    ? TwoWords(context.s('issue'), context.s('saveTask'))
                    : Text(context.s('save')),
              ),
              if (old != null) ...[
                const SizedBox(height: 10),
                QuietButton(
                  onPressed: () => _save(done: !old.done),
                  child: Text(context.s(old.done ? 'reopen' : 'markDone')),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// Minus, number, plus.
class Stepper2 extends StatelessWidget {
  final int value, min, max, step;
  final String? text;
  final ValueChanged<int> onChanged;
  const Stepper2({
    super.key,
    required this.value,
    required this.min,
    required this.max,
    required this.onChanged,
    this.step = 1,
    this.text,
  });

  @override
  Widget build(BuildContext context) {
    Widget button(IconData icon, int next) => IconButton.filled(
      onPressed: next < min || next > max ? null : () => onChanged(next),
      tooltip: '$next',
      style: IconButton.styleFrom(
        backgroundColor: context.colors.control,
        foregroundColor: context.colors.text,
        minimumSize: const Size.square(48),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
      icon: Icon(icon),
    );
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        button(Icons.remove, value - step),
        ConstrainedBox(
          constraints: const BoxConstraints(minWidth: 76),
          child: Text(
            text ?? '$value',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: text == null ? 24 : 17,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
        button(Icons.add, value + step),
      ],
    );
  }
}

/// A small dialog with one text field. Returns null when cancelled.
Future<String?> askText(
  BuildContext context, {
  required String title,
  required String label,
  required String yes,
  String initial = '',
  int maxLength = 40,
  String? help,
  bool code = false,
  String? hint,
  bool allowEmpty = false,
  String? error,
}) {
  final form = GlobalKey<FormState>();
  final field = TextEditingController(text: initial);
  return showDialog<String>(
    context: context,
    builder: (c) {
      void done() {
        if (form.currentState!.validate()) {
          final t = field.text.trim();
          Navigator.pop(c, code ? t.toUpperCase() : t);
        }
      }

      return AlertDialog(
        title: Text(title, style: c.type.titleMedium!.copyWith(fontSize: 20)),
        scrollable: true,
        content: Form(
          key: form,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              TextFormField(
                controller: field,
                autofocus: true,
                maxLength: maxLength,
                maxLines: hint == null ? 1 : 4,
                minLines: 1,
                autocorrect: !code,
                textCapitalization: code
                    ? TextCapitalization.characters
                    : TextCapitalization.sentences,
                onFieldSubmitted: (_) => done(),
                decoration: InputDecoration(labelText: label, hintText: hint),
                validator: (v) {
                  final t = v!.trim();
                  if (code && t.length != 6) return error;
                  return t.isEmpty && !allowEmpty ? (error ?? label) : null;
                },
              ),
              if (help != null) Text(help, style: c.type.bodySmall),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(c),
            child: Text(c.s('cancel')),
          ),
          TextButton(
            onPressed: done,
            style: TextButton.styleFrom(foregroundColor: c.colors.accentText),
            child: Text(yes),
          ),
        ],
      );
    },
  );
}
