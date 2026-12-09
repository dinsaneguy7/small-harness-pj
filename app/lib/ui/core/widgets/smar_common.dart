import 'package:flutter/material.dart';

import '../theme/smar_theme.dart';

class SmarSectionLabel extends StatelessWidget {
  const SmarSectionLabel(this.text, {super.key, this.topPadding = 24});

  final String text;
  final double topPadding;

  @override
  Widget build(BuildContext context) {
    final c = context.smar;
    return Semantics(
      header: true,
      child: Padding(
        padding: EdgeInsets.only(top: topPadding, bottom: 12),
        child: Text(
          text.toUpperCase(),
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            letterSpacing: 0.96,
            color: c.muted,
          ),
        ),
      ),
    );
  }
}

class SmarChip extends StatelessWidget {
  const SmarChip({
    super.key,
    required this.label,
    this.accented = false,
  });

  final String label;
  final bool accented;

  @override
  Widget build(BuildContext context) {
    final c = context.smar;
    return Container(
      constraints: const BoxConstraints(minHeight: 30),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
      decoration: BoxDecoration(
        color: c.canvas,
        borderRadius: BorderRadius.circular(999),
        border: accented ? Border.all(color: c.accent, width: 1) : null,
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w500,
          color: accented ? c.text : c.text2,
        ),
      ),
    );
  }
}

class SmarPrimaryButton extends StatelessWidget {
  const SmarPrimaryButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.expand = false,
    this.compact = false,
  });

  final String label;
  final VoidCallback? onPressed;
  final bool expand;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final c = context.smar;
    final button = FilledButton(
      onPressed: onPressed,
      style: FilledButton.styleFrom(
        backgroundColor: c.accent,
        foregroundColor: c.onAccent,
        disabledBackgroundColor: c.soft2,
        disabledForegroundColor: c.muted,
        minimumSize: Size(expand ? double.infinity : 0, compact ? 44 : 48),
        padding: EdgeInsets.symmetric(horizontal: compact ? 16 : 20, vertical: 10),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(SmarTheme.radius),
        ),
        textStyle: TextStyle(
          fontSize: compact ? 14 : 16,
          fontWeight: FontWeight.w500,
        ),
      ),
      child: Text(label),
    );
    return expand ? SizedBox(width: double.infinity, child: button) : button;
  }
}

class SmarSecondaryButton extends StatelessWidget {
  const SmarSecondaryButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.expand = false,
    this.compact = false,
  });

  final String label;
  final VoidCallback? onPressed;
  final bool expand;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final c = context.smar;
    final button = TextButton(
      onPressed: onPressed,
      style: TextButton.styleFrom(
        backgroundColor: c.soft,
        foregroundColor: c.text,
        minimumSize: Size(expand ? double.infinity : 0, compact ? 44 : 48),
        padding: EdgeInsets.symmetric(horizontal: compact ? 16 : 20, vertical: 10),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(SmarTheme.radius),
        ),
        textStyle: TextStyle(
          fontSize: compact ? 14 : 16,
          fontWeight: FontWeight.w500,
        ),
      ),
      child: Text(label),
    );
    return expand ? SizedBox(width: double.infinity, child: button) : button;
  }
}

class SmarRadioRow extends StatelessWidget {
  const SmarRadioRow({
    super.key,
    required this.title,
    this.subtitle,
    required this.selected,
    required this.onTap,
  });

  final String title;
  final String? subtitle;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.smar;
    return Semantics(
      inMutuallyExclusiveGroup: true,
      selected: selected,
      button: true,
      label: subtitle != null ? '$title, $subtitle' : title,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(SmarTheme.radius),
        child: Container(
          constraints: const BoxConstraints(minHeight: 52),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(
            color: c.soft,
            borderRadius: BorderRadius.circular(SmarTheme.radius),
            border: selected ? Border.all(color: c.accent, width: 1.5) : null,
          ),
          child: Row(
            children: [
              Container(
                width: 18,
                height: 18,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: selected ? c.accent : c.canvas,
                  border: Border.all(
                    color: selected ? c.accent : c.lineStrong,
                    width: selected ? 4.5 : 1.5,
                  ),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                        color: c.text,
                      ),
                    ),
                    if (subtitle != null && subtitle!.isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Text(
                        subtitle!,
                        style: TextStyle(
                          fontSize: 14,
                          color: c.muted,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

Future<T?> showSmarSheet<T>({
  required BuildContext context,
  required String title,
  String? subtitle,
  required Widget Function(BuildContext sheetContext) builder,
}) {
  return showModalBottomSheet<T>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (sheetCtx) {
      final c = sheetCtx.smar;
      final viewInsets = MediaQuery.viewInsetsOf(sheetCtx);
      return Padding(
        padding: EdgeInsets.only(bottom: viewInsets.bottom),
        child: Container(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.sizeOf(sheetCtx).height * 0.82,
          ),
          decoration: BoxDecoration(
            color: c.canvas,
            borderRadius: const BorderRadius.vertical(
              top: Radius.circular(SmarTheme.radius),
            ),
          ),
          child: SafeArea(
            top: false,
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(24, 12, 24, 24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Center(
                    child: Container(
                      width: 36,
                      height: 4,
                      margin: const EdgeInsets.only(bottom: 16),
                      decoration: BoxDecoration(
                        color: c.lineStrong,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),
                  Semantics(
                    header: true,
                    child: Text(
                      title,
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w600,
                        letterSpacing: -0.4,
                        color: c.text,
                      ),
                    ),
                  ),
                  if (subtitle != null && subtitle.isNotEmpty) ...[
                    const SizedBox(height: 4),
                    Text(
                      subtitle,
                      style: TextStyle(
                        fontSize: 14,
                        height: 1.5,
                        color: c.muted,
                      ),
                    ),
                  ],
                  const SizedBox(height: 16),
                  builder(sheetCtx),
                ],
              ),
            ),
          ),
        ),
      );
    },
  );
}

void showSmarToast(BuildContext context, String message) {
  final messenger = ScaffoldMessenger.maybeOf(context);
  if (messenger == null) return;
  messenger
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        content: Text(message),
        duration: const Duration(milliseconds: 2400),
      ),
    );
}
