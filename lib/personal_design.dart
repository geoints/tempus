// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import 'design.dart';

const _serif = 'TempusSerif';

class PersonalLinks extends StatelessWidget {
  const PersonalLinks({
    required this.openGym,
    required this.openWardrobe,
    super.key,
  });

  final VoidCallback openGym;
  final VoidCallback openWardrobe;

  @override
  Widget build(BuildContext context) => Wrap(
    spacing: 8,
    runSpacing: 8,
    children: [
      OutlinedButton.icon(
        onPressed: openGym,
        icon: const Icon(Icons.fitness_center),
        label: const Text('Gym'),
      ),
      OutlinedButton.icon(
        onPressed: openWardrobe,
        icon: const Icon(Icons.checkroom_outlined),
        label: const Text('Гардероб'),
      ),
    ],
  );
}

class PersonalBanner extends StatelessWidget {
  const PersonalBanner({
    required this.title,
    required this.quote,
    this.art,
    super.key,
  });

  final String title;
  final String quote;
  final String? art;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      borderRadius: BorderRadius.circular(18),
      border: Border.all(color: bronze.withValues(alpha: .4)),
      color: const Color(0xff241a14),
    ),
    child: ClipRRect(
      borderRadius: BorderRadius.circular(18),
      child: Stack(
        children: [
          if (art case final String image) ...[
            Positioned.fill(
              child: Image.asset(
                image,
                fit: BoxFit.cover,
                alignment: const Alignment(0, -.45),
              ),
            ),
            const Positioned.fill(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    stops: [0, .63, 1],
                    colors: [
                      Color(0xe81a120e),
                      Color(0x9c1a120e),
                      Color(0x141a120e),
                    ],
                  ),
                ),
              ),
            ),
          ],
          const Positioned.fill(
            child: IgnorePointer(child: CustomPaint(painter: _BronzeBorder())),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 28, 20, 31),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontFamily: _serif,
                    fontSize: 36,
                    color: paper,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  quote,
                  style: const TextStyle(
                    fontFamily: _serif,
                    fontSize: 13,
                    fontStyle: FontStyle.italic,
                    color: bronze,
                    height: 1.45,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    ),
  );
}

class _BronzeBorder extends CustomPainter {
  const _BronzeBorder();

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = bronze.withValues(alpha: .40)
      ..strokeWidth = 1
      ..style = PaintingStyle.stroke;
    for (final y in [10.0, size.height - 11]) {
      for (double x = 16; x + 20 < size.width - 14; x += 20) {
        final sign = y < 15 ? 1 : -1;
        canvas.drawPath(
          Path()
            ..moveTo(x, y)
            ..lineTo(x + 14, y)
            ..lineTo(x + 14, y + 5 * sign)
            ..lineTo(x + 5, y + 5 * sign)
            ..lineTo(x + 5, y + 2 * sign)
            ..lineTo(x + 10, y + 2 * sign),
          paint,
        );
      }
    }
  }

  @override
  bool shouldRepaint(_BronzeBorder oldDelegate) => false;
}

Future<bool> confirmPersonalRemoval(
  BuildContext context,
  String title, {
  String? detail,
}) async =>
    await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(title),
        content: detail == null ? null : Text(detail),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Отмена'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Подтвердить'),
          ),
        ],
      ),
    ) ??
    false;

class PersonalForm extends StatelessWidget {
  const PersonalForm({
    required this.formKey,
    required this.children,
    super.key,
  });

  final GlobalKey<FormState> formKey;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Form(
    key: formKey,
    child: SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 12,
        children: children,
      ),
    ),
  );
}
