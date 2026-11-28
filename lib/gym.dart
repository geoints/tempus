// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import 'design.dart';
import 'editor.dart';
import 'personal_design.dart';
import 'records.dart';
import 'store.dart';

const _days = [
  'Понедельник',
  'Вторник',
  'Среда',
  'Четверг',
  'Пятница',
  'Суббота',
  'Воскресенье',
];
const _gymArt = 'assets/tempus-gym.webp';

String _kg(int grams) => NumberFormat('0.###', 'ru').format(grams / 1000);

class GymPage extends ConsumerStatefulWidget {
  const GymPage({super.key});

  @override
  ConsumerState<GymPage> createState() => _GymPageState();
}

class _GymPageState extends ConsumerState<GymPage> {
  bool _progress = false;
  int? _selected;

  void _edit({
    GymExercise? exercise,
    GymExercise? forExercise,
    GymResult? result,
  }) {
    Navigator.of(context, rootNavigator: true).push<void>(
      MaterialPageRoute(
        fullscreenDialog: true,
        builder: (_) => _GymEditor(
          exercise: exercise,
          forExercise: forExercise,
          result: result,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Тренажёрный зал')),
    body: ref
        .watch(gymExercisesProvider)
        .when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (error, _) => Center(
            child: TextButton(
              onPressed: () => ref.invalidate(gymExercisesProvider),
              child: const Text('Повторить загрузку'),
            ),
          ),
          data: (exercises) => PageList(
            children: [
              const PersonalBanner(
                title: 'Gym',
                quote: '«Сила растёт с каждым подходом»',
                art: _gymArt,
              ),
              SegmentedButton<bool>(
                segments: const [
                  ButtonSegment(value: false, label: Text('Программа')),
                  ButtonSegment(value: true, label: Text('Прогресс')),
                ],
                selected: {_progress},
                onSelectionChanged: (set) =>
                    setState(() => _progress = set.single),
              ),
              if (_progress) ..._history(exercises) else ..._program(exercises),
            ],
          ),
        ),
  );

  List<Widget> _program(List<GymExercise> exercises) {
    final active = exercises.where((item) => item.active).toList();
    return [
      FilledButton.icon(
        onPressed: () => _edit(),
        icon: const Icon(Icons.add),
        label: const Text('Добавить упражнение'),
      ),
      if (active.isEmpty)
        const EmptyCard('Добавь первое упражнение в программу.'),
      for (var day = DateTime.monday; day <= DateTime.sunday; day++)
        if (active.any((exercise) => exercise.weekday == day)) ...[
          SectionTitle(_days[day - 1]),
          for (final exercise in active.where((item) => item.weekday == day))
            Surface(
              padding: EdgeInsets.zero,
              child: ListTile(
                leading: ClipRRect(
                  borderRadius: BorderRadius.circular(10),
                  child: Image.asset(
                    _gymArt,
                    width: 42,
                    height: 42,
                    fit: BoxFit.cover,
                    alignment: const Alignment(.82, -.15),
                    cacheWidth: 240,
                    excludeFromSemantics: true,
                  ),
                ),
                title: Text(exercise.title),
                subtitle: Text(
                  '${exercise.sets} подх. × ${exercise.reps} повт.',
                ),
                onTap: () => _edit(exercise: exercise),
                trailing: IconButton(
                  tooltip: 'Записать результат',
                  icon: const Icon(Icons.add_chart, color: bronze),
                  onPressed: () => _edit(forExercise: exercise),
                ),
              ),
            ),
        ],
    ];
  }

  List<Widget> _history(List<GymExercise> exercises) => ref
      .watch(gymResultsProvider)
      .when(
        loading: () => const [Center(child: CircularProgressIndicator())],
        error: (error, _) => [
          TextButton(
            onPressed: () => ref.invalidate(gymResultsProvider),
            child: const Text('Повторить загрузку'),
          ),
        ],
        data: (results) {
          final available = exercises
              .where(
                (exercise) =>
                    exercise.active ||
                    results.any((result) => result.exerciseId == exercise.id),
              )
              .toList();
          if (available.isEmpty) {
            return const [
              EmptyCard(
                'Добавь упражнение в программу, чтобы записывать прогресс.',
              ),
            ];
          }
          final exercise =
              available.where((item) => item.id == _selected).firstOrNull ??
              available.first;
          final history = results.where((row) => row.exerciseId == exercise.id);
          final weeks = <DateTime, List<GymResult>>{};
          for (final row in history) {
            final monday = DateTime(
              row.day.year,
              row.day.month,
              row.day.day - row.day.weekday + 1,
            );
            (weeks[monday] ??= []).add(row);
          }
          return [
            DropdownButtonFormField<int>(
              key: ValueKey(exercise.id),
              initialValue: exercise.id,
              isExpanded: true,
              decoration: const InputDecoration(labelText: 'Упражнение'),
              items: [
                for (final item in available)
                  DropdownMenuItem(
                    value: item.id,
                    child: Text(item.title, overflow: TextOverflow.ellipsis),
                  ),
              ],
              onChanged: (value) => setState(() => _selected = value),
            ),
            FilledButton.icon(
              onPressed: () => _edit(forExercise: exercise),
              icon: const Icon(Icons.add),
              label: const Text('Записать результат'),
            ),
            if (weeks.isEmpty)
              const EmptyCard('Запиши вес и повторения после тренировки.'),
            for (final entry in weeks.entries)
              Surface(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Неделя с ${shortDate(entry.key)} ${entry.key.year}',
                      style: const TextStyle(
                        color: bronze,
                        fontFamily: 'TempusSerif',
                        fontSize: 17,
                      ),
                    ),
                    const SizedBox(height: 6),
                    for (final row in entry.value)
                      ListTile(
                        contentPadding: EdgeInsets.zero,
                        title: Text(
                          row.weightGrams == 0
                              ? 'Без веса'
                              : '${_kg(row.weightGrams)} кг',
                        ),
                        subtitle: Text(
                          '${shortDate(row.day)} · ${row.reps.join(' / ')} повт.',
                        ),
                        trailing: const Icon(Icons.edit_outlined),
                        onTap: () => _edit(forExercise: exercise, result: row),
                      ),
                  ],
                ),
              ),
          ];
        },
      );
}

class _GymEditor extends ConsumerStatefulWidget {
  const _GymEditor({this.exercise, this.forExercise, this.result});

  final GymExercise? exercise;
  final GymExercise? forExercise;
  final GymResult? result;

  @override
  ConsumerState<_GymEditor> createState() => _GymEditorState();
}

class _GymEditorState extends ConsumerState<_GymEditor> {
  final _form = GlobalKey<FormState>();
  bool _busy = false;
  bool get _logging => widget.forExercise != null;

  late int _weekday = widget.exercise?.weekday ?? DateTime.now().weekday;
  late DateTime _date = widget.result?.day ?? dayOnly(DateTime.now());
  late final _title = TextEditingController(text: widget.exercise?.title);
  late final _sets = TextEditingController(
    text: (widget.exercise?.sets ?? 3).toString(),
  );
  late final _reps = TextEditingController(
    text: _logging
        ? widget.result?.reps.join(', ') ?? ''
        : (widget.exercise?.reps ?? 12).toString(),
  );
  late final _weight = TextEditingController(
    text: widget.result == null ? '' : _kg(widget.result!.weightGrams),
  );

  @override
  void dispose() {
    _title.dispose();
    _sets.dispose();
    _reps.dispose();
    _weight.dispose();
    super.dispose();
  }

  List<int>? _parseReps(String value) {
    final parts = value.trim().split(RegExp(r'[\s,;/]+'));
    if (parts.length > 50) return null;
    final reps = <int>[];
    for (final part in parts) {
      final count = int.tryParse(part);
      if (count == null || count < 1 || count > 999) return null;
      reps.add(count);
    }
    return reps;
  }

  int? _parseWeight(String value) {
    final text = value.trim().replaceAll(',', '.');
    if (text.isEmpty) return 0;
    if (!RegExp(r'^\d{1,4}(\.\d{1,3})?$').hasMatch(text)) return null;
    return (double.parse(text) * 1000).round();
  }

  Future<void> _save() async {
    if (_busy || !_form.currentState!.validate()) return;
    setState(() => _busy = true);
    try {
      final db = ref.read(databaseProvider);
      if (_logging) {
        await db.saveGymResult(
          GymResult(
            widget.result?.id ?? 0,
            widget.forExercise!.id,
            _date,
            _parseWeight(_weight.text)!,
            _parseReps(_reps.text)!,
          ),
        );
        ref.invalidate(gymResultsProvider);
      } else {
        await db.saveExercise(
          GymExercise(
            widget.exercise?.id ?? 0,
            _title.text.trim(),
            _weekday,
            int.parse(_sets.text.trim()),
            int.parse(_reps.text.trim()),
          ),
        );
        ref.invalidate(gymExercisesProvider);
      }
      if (mounted) Navigator.pop(context);
    } catch (_) {
      if (mounted) notify(context, 'Не удалось сохранить запись');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _remove() async {
    final confirmed = await confirmPersonalRemoval(
      context,
      _logging ? 'Удалить результат?' : 'Убрать упражнение из программы?',
      detail: _logging ? null : 'Записанные результаты останутся в прогрессе.',
    );
    if (!mounted || !confirmed || _busy) return;
    setState(() => _busy = true);
    try {
      final db = ref.read(databaseProvider);
      if (_logging) {
        await db.deleteGymResult(widget.result!.id);
        ref.invalidate(gymResultsProvider);
      } else {
        await db.archiveExercise(widget.exercise!.id);
        ref.invalidate(gymExercisesProvider);
      }
      if (mounted) Navigator.pop(context);
    } catch (_) {
      if (mounted) notify(context, 'Не удалось удалить запись');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  String? _positive(String? value, int max) {
    final number = int.tryParse(value?.trim() ?? '');
    return number == null || number < 1 || number > max ? 'От 1 до $max' : null;
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: Text(_logging ? 'Результат тренировки' : 'Упражнение'),
      actions: [
        if (widget.exercise != null || widget.result != null)
          IconButton(
            tooltip: 'Удалить',
            onPressed: _busy ? null : _remove,
            icon: const Icon(Icons.delete_outline),
          ),
      ],
    ),
    body: PersonalForm(
      formKey: _form,
      children: [
        if (_logging) ...[
          PageHeading(widget.forExercise!.title),
          OutlinedButton.icon(
            onPressed: _busy
                ? null
                : () async {
                    final picked = await pickDay(context, _date);
                    if (mounted && picked != null) {
                      setState(() => _date = picked);
                    }
                  },
            icon: const Icon(Icons.calendar_today_outlined),
            label: Text('${shortDate(_date)} ${_date.year}'),
          ),
          TextFormField(
            controller: _weight,
            enabled: !_busy,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: const InputDecoration(
              labelText: 'Вес, кг',
              hintText: '32,5',
            ),
            validator: (value) =>
                _parseWeight(value ?? '') == null ? 'Например, 32,5' : null,
          ),
          TextFormField(
            controller: _reps,
            enabled: !_busy,
            decoration: const InputDecoration(
              labelText: 'Повторения по подходам',
              hintText: '12, 10, 8',
            ),
            validator: (value) =>
                _parseReps(value ?? '') == null ? 'Например, 12, 10, 8' : null,
          ),
        ] else ...[
          TextFormField(
            controller: _title,
            enabled: !_busy,
            maxLength: 100,
            decoration: const InputDecoration(labelText: 'Название упражнения'),
            validator: (value) =>
                value?.trim().isNotEmpty == true ? null : 'Напиши название',
          ),
          DropdownButtonFormField<int>(
            initialValue: _weekday,
            decoration: const InputDecoration(labelText: 'День программы'),
            items: [
              for (var day = 1; day <= 7; day++)
                DropdownMenuItem(value: day, child: Text(_days[day - 1])),
            ],
            onChanged: _busy
                ? null
                : (value) => setState(() => _weekday = value!),
          ),
          TextFormField(
            controller: _sets,
            enabled: !_busy,
            keyboardType: TextInputType.number,
            decoration: const InputDecoration(labelText: 'Подходы'),
            validator: (value) => _positive(value, 50),
          ),
          TextFormField(
            controller: _reps,
            enabled: !_busy,
            keyboardType: TextInputType.number,
            decoration: const InputDecoration(
              labelText: 'Повторения в подходе',
            ),
            validator: (value) => _positive(value, 999),
          ),
        ],
        FilledButton(
          onPressed: _busy ? null : _save,
          child: const Text('Сохранить'),
        ),
      ],
    ),
  );
}
