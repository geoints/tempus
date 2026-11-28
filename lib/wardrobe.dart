import 'dart:typed_data';

// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'design.dart';
import 'editor.dart';
import 'personal_design.dart';
import 'photo_selection.dart';
import 'store.dart';

class WardrobePage extends ConsumerWidget {
  const WardrobePage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) => Scaffold(
    appBar: AppBar(title: const Text('Гардероб')),
    body: ref
        .watch(outfitsProvider)
        .when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (error, _) => Center(
            child: TextButton(
              onPressed: () => ref.invalidate(outfitsProvider),
              child: const Text('Повторить загрузку'),
            ),
          ),
          data: (outfits) => PageList(
            children: [
              const PersonalBanner(
                title: 'Гардероб',
                quote: '«Стиль начинается с деталей»',
              ),
              FilledButton.icon(
                onPressed: () => _editOutfit(context),
                icon: const Icon(Icons.add_photo_alternate_outlined),
                label: const Text('Добавить образ'),
              ),
              if (outfits.isEmpty)
                const EmptyCard('Добавь фото первого готового образа.'),
              for (final outfit in outfits)
                _OutfitCard(key: ValueKey(outfit.id), outfit: outfit),
            ],
          ),
        ),
  );
}

Future<void> _editOutfit(BuildContext context, [Outfit? outfit]) =>
    Navigator.of(context, rootNavigator: true).push<void>(
      MaterialPageRoute(
        fullscreenDialog: true,
        builder: (_) => _OutfitEditor(outfit),
      ),
    );

class _OutfitCard extends ConsumerWidget {
  const _OutfitCard({required this.outfit, super.key});

  final Outfit outfit;

  @override
  Widget build(BuildContext context, WidgetRef ref) => Surface(
    padding: EdgeInsets.zero,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AspectRatio(
          aspectRatio: 4 / 5,
          child: _OutfitPhoto(
            ref.watch(outfitPhotoProvider(outfit.id)).valueOrNull,
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 8, 15),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      outfit.title,
                      style: const TextStyle(
                        fontFamily: 'TempusSerif',
                        fontSize: 21,
                        color: paper,
                      ),
                    ),
                    if (outfit.occasion.isNotEmpty) ...[
                      const SizedBox(height: 5),
                      Text(
                        outfit.occasion,
                        style: const TextStyle(color: bronze),
                      ),
                    ],
                    if (outfit.caption.isNotEmpty) ...[
                      const SizedBox(height: 7),
                      Text(
                        outfit.caption,
                        style: const TextStyle(color: muted),
                      ),
                    ],
                  ],
                ),
              ),
              IconButton(
                onPressed: () => _editOutfit(context, outfit),
                tooltip: 'Редактировать образ',
                icon: const Icon(Icons.edit_outlined),
              ),
            ],
          ),
        ),
      ],
    ),
  );
}

class _OutfitPhoto extends StatelessWidget {
  const _OutfitPhoto(this.bytes);

  final Uint8List? bytes;

  @override
  Widget build(BuildContext context) {
    const placeholder = Center(
      child: Icon(Icons.checkroom_outlined, color: bronze, size: 36),
    );
    return ColoredBox(
      color: ink,
      child: bytes == null
          ? placeholder
          : Image.memory(
              bytes!,
              fit: BoxFit.cover,
              cacheWidth: 1080,
              errorBuilder: (_, _, _) => placeholder,
            ),
    );
  }
}

class _OutfitEditor extends ConsumerStatefulWidget {
  const _OutfitEditor(this.outfit);
  final Outfit? outfit;

  @override
  ConsumerState<_OutfitEditor> createState() => _OutfitEditorState();
}

class _OutfitEditorState extends ConsumerState<_OutfitEditor> {
  final _form = GlobalKey<FormState>();
  late final _title = TextEditingController(text: widget.outfit?.title);
  late final _occasion = TextEditingController(text: widget.outfit?.occasion);
  late final _caption = TextEditingController(text: widget.outfit?.caption);
  Uint8List? _photo;
  bool _busy = false;

  @override
  void dispose() {
    _title.dispose();
    _occasion.dispose();
    _caption.dispose();
    super.dispose();
  }

  Future<void> _choosePhoto() async {
    setState(() => _busy = true);
    try {
      final chosen = await pickLocalPhoto();
      if (mounted && chosen != null) setState(() => _photo = chosen);
    } on FormatException catch (error) {
      if (mounted) notify(context, error.message);
    } catch (_) {
      if (mounted) notify(context, 'Не удалось открыть фото');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _save() async {
    if (_busy || !_form.currentState!.validate()) return;
    if (_photo == null && widget.outfit == null) {
      notify(context, 'Выбери фото образа');
      return;
    }
    setState(() => _busy = true);
    try {
      final id = widget.outfit?.id ?? 0;
      await ref
          .read(databaseProvider)
          .saveOutfit(
            Outfit(
              id,
              _title.text.trim(),
              _occasion.text.trim(),
              _caption.text.trim(),
            ),
            _photo,
          );
      ref.invalidate(outfitsProvider);
      if (id != 0 && _photo != null) ref.invalidate(outfitPhotoProvider(id));
      if (mounted) Navigator.pop(context);
    } catch (_) {
      if (mounted) notify(context, 'Не удалось сохранить образ');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _delete() async {
    final confirmed = await confirmPersonalRemoval(context, 'Удалить образ?');
    if (!mounted || !confirmed || _busy) return;
    setState(() => _busy = true);
    try {
      final id = widget.outfit!.id;
      await ref.read(databaseProvider).deleteOutfit(id);
      ref.invalidate(outfitsProvider);
      ref.invalidate(outfitPhotoProvider(id));
      if (mounted) Navigator.pop(context);
    } catch (_) {
      if (mounted) notify(context, 'Не удалось удалить образ');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final outfit = widget.outfit;
    final photo =
        _photo ??
        (outfit == null
            ? null
            : ref.watch(outfitPhotoProvider(outfit.id)).valueOrNull);
    return Scaffold(
      appBar: AppBar(
        title: Text(outfit == null ? 'Новый образ' : 'Редактирование'),
        actions: [
          if (outfit != null)
            IconButton(
              tooltip: 'Удалить образ',
              onPressed: _busy ? null : _delete,
              icon: const Icon(Icons.delete_outline),
            ),
        ],
      ),
      body: PersonalForm(
        formKey: _form,
        children: [
          if (photo != null)
            Surface(
              padding: EdgeInsets.zero,
              child: AspectRatio(
                aspectRatio: 4 / 3,
                child: _OutfitPhoto(photo),
              ),
            ),
          OutlinedButton.icon(
            onPressed: _busy ? null : _choosePhoto,
            icon: const Icon(Icons.image_outlined),
            label: Text(photo == null ? 'Выбрать фото' : 'Заменить фото'),
          ),
          TextFormField(
            controller: _title,
            enabled: !_busy,
            maxLength: 100,
            decoration: const InputDecoration(labelText: 'Название образа'),
            validator: (value) =>
                value?.trim().isNotEmpty == true ? null : 'Напиши название',
          ),
          TextFormField(
            controller: _occasion,
            enabled: !_busy,
            maxLength: 100,
            decoration: const InputDecoration(
              labelText: 'Куда',
              hintText: 'В театр',
            ),
          ),
          TextFormField(
            controller: _caption,
            enabled: !_busy,
            maxLength: 600,
            minLines: 2,
            maxLines: 4,
            decoration: const InputDecoration(
              labelText: 'Как сочетать',
              hintText: 'Пальто, белая сорочка и часы',
            ),
          ),
          FilledButton(
            onPressed: _busy ? null : _save,
            child: const Text('Сохранить'),
          ),
        ],
      ),
    );
  }
}
