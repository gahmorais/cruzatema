import 'package:material_ui/material_ui.dart';

/// On-screen A–Z keyboard in QWERTY order with a backspace key.
///
/// Letters only: accents are not needed because answers are normalized.
class LetterKeyboard extends StatelessWidget {
  /// Creates the keyboard.
  const new({
    required this.onLetter,
    required this.onBackspace,
    required this.backspaceLabel,
    super.key,
  });

  /// Called with the uppercase letter of the key tapped.
  final ValueChanged<String> onLetter;

  /// Called when the backspace key is tapped.
  final VoidCallback onBackspace;

  /// Accessibility label of the backspace key (localized by the app).
  final String backspaceLabel;

  /// Rows of letter keys.
  static const rows = ['QWERTYUIOP', 'ASDFGHJKL', 'ZXCVBNM'];

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        // The widest row has 10 keys.
        final keyWidth = constraints.maxWidth / 10;
        return Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (final (i, row) in rows.indexed)
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  for (final letter in row.split(''))
                    _Key(
                      width: keyWidth,
                      label: letter,
                      onTap: () => onLetter(letter),
                      child: Text(letter),
                    ),
                  if (i == rows.length - 1)
                    _Key(
                      width: keyWidth * 1.5,
                      label: backspaceLabel,
                      onTap: onBackspace,
                      child: const Icon(Icons.backspace_outlined, size: 20),
                    ),
                ],
              ),
          ],
        );
      },
    );
  }
}

class _Key extends StatelessWidget {
  const new({
    required this.width,
    required this.label,
    required this.onTap,
    required this.child,
  });

  final double width;
  final String label;
  final VoidCallback onTap;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return SizedBox(
      width: width,
      height: 52,
      child: Padding(
        padding: const EdgeInsets.all(2),
        child: Semantics(
          button: true,
          label: label,
          excludeSemantics: true,
          child: Material(
            color: scheme.surfaceContainerHighest,
            borderRadius: BorderRadius.circular(6),
            child: InkWell(
              borderRadius: BorderRadius.circular(6),
              onTap: onTap,
              child: Center(
                child: DefaultTextStyle.merge(
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    color: scheme.onSurface,
                    fontWeight: FontWeight.w600,
                  ),
                  child: child,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
