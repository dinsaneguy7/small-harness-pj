import 'package:flutter/material.dart';

import 'package:smar/domain/models/agent.dart';
import 'package:smar/ui/core/theme/smar_theme.dart';

/// Vector brand mark matching the SMAR geometric frame + vermillion S-curve.
class SmarBrandMark extends StatelessWidget {
  const SmarBrandMark({super.key, this.size = 26});

  final double size;

  @override
  Widget build(BuildContext context) {
    final c = context.smar;
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(
        painter: _BrandMarkPainter(ink: c.text, accent: c.accent),
      ),
    );
  }
}

class _BrandMarkPainter extends CustomPainter {
  const _BrandMarkPainter({required this.ink, required this.accent});

  final Color ink;
  final Color accent;

  @override
  void paint(Canvas canvas, Size size) {
    final sx = size.width / 48.0;
    final sy = size.height / 48.0;
    canvas.save();
    canvas.scale(sx, sy);

    final framePaint = Paint()
      ..color = ink
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.6
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final frame = Path()
      ..moveTo(14, 6)
      ..lineTo(6, 6)
      ..lineTo(6, 14)
      ..moveTo(34, 6)
      ..lineTo(42, 6)
      ..lineTo(42, 14)
      ..moveTo(42, 34)
      ..lineTo(42, 42)
      ..lineTo(34, 42)
      ..moveTo(14, 42)
      ..lineTo(6, 42)
      ..lineTo(6, 34);
    canvas.drawPath(frame, framePaint);

    final dotPaint = Paint()..color = ink;
    canvas.drawCircle(const Offset(6, 24), 2.2, dotPaint);
    canvas.drawCircle(const Offset(42, 24), 2.2, dotPaint);

    final sPaint = Paint()
      ..color = accent
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.8
      ..strokeCap = StrokeCap.round;

    final sPath = Path()
      ..moveTo(30, 18)
      ..cubicTo(30, 13.5, 16, 13.5, 16, 19)
      ..cubicTo(16, 24.5, 30, 22, 30, 28)
      ..cubicTo(30, 33.5, 16, 33.5, 16, 29);
    canvas.drawPath(sPath, sPaint);

    canvas.restore();
  }

  @override
  bool shouldRepaint(_BrandMarkPainter oldDelegate) =>
      oldDelegate.ink != ink || oldDelegate.accent != accent;
}

class HeroBuilderArt extends StatelessWidget {
  const HeroBuilderArt({super.key, this.size = 72});

  final double size;

  @override
  Widget build(BuildContext context) {
    final c = context.smar;
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(painter: _HeroArtPainter(color: c.artInk)),
    );
  }
}

class _HeroArtPainter extends CustomPainter {
  const _HeroArtPainter({required this.color});
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.width / 84.0, size.height / 84.0);

    canvas.drawCircle(
      const Offset(42, 42),
      40,
      Paint()..color = color.withValues(alpha: 0.07),
    );

    final stroke = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final bubble = RRect.fromRectAndRadius(
      const Rect.fromLTWH(24, 23, 36, 26),
      const Radius.circular(7),
    );
    canvas.drawRRect(bubble, stroke);

    final star = Path()
      ..moveTo(42, 30)
      ..lineTo(42, 42)
      ..moveTo(36, 36)
      ..lineTo(48, 36)
      ..moveTo(37.6, 31.6)
      ..lineTo(46.4, 40.4)
      ..moveTo(46.4, 31.6)
      ..lineTo(37.6, 40.4);
    canvas.drawPath(star, stroke);

    final spark = Path()
      ..moveTo(62, 20)
      ..quadraticBezierTo(62.5, 22.5, 65, 23)
      ..quadraticBezierTo(62.5, 23.5, 62, 26)
      ..quadraticBezierTo(61.5, 23.5, 59, 23)
      ..quadraticBezierTo(61.5, 22.5, 62, 20);
    canvas.drawPath(spark, stroke);

    canvas.restore();
  }

  @override
  bool shouldRepaint(_HeroArtPainter oldDelegate) => oldDelegate.color != color;
}

class EmptyAgentsArt extends StatelessWidget {
  const EmptyAgentsArt({super.key});

  @override
  Widget build(BuildContext context) {
    final c = context.smar;
    return SizedBox(
      width: 96,
      height: 80,
      child: CustomPaint(painter: _EmptyArtPainter(color: c.artInk)),
    );
  }
}

class _EmptyArtPainter extends CustomPainter {
  const _EmptyArtPainter({required this.color});
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawCircle(
      const Offset(44, 40),
      26,
      Paint()..color = color.withValues(alpha: 0.07),
    );
    final p = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(const Offset(32, 28), const Offset(54, 28), p);
    canvas.drawLine(const Offset(32, 35), const Offset(47, 35), p);
    canvas.drawLine(const Offset(32, 42), const Offset(51, 42), p);
  }

  @override
  bool shouldRepaint(_EmptyArtPainter oldDelegate) => oldDelegate.color != color;
}

class AgentGlyphIcon extends StatelessWidget {
  const AgentGlyphIcon({
    super.key,
    required this.artKey,
    this.size = 24,
    this.color,
  });

  final String artKey;
  final double size;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final c = color ?? context.smar.artInk;
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(painter: _GlyphPainter(artKey: artKey, color: c)),
    );
  }
}

class _GlyphPainter extends CustomPainter {
  const _GlyphPainter({required this.artKey, required this.color});

  final String artKey;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.width / 24.0, size.height / 24.0);
    final p = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    switch (artKey) {
      case 'hanger':
        canvas.drawCircle(const Offset(12, 5.4), 1.9, p);
        final path = Path()
          ..moveTo(12, 7.3)
          ..lineTo(12, 10.1)
          ..lineTo(4.3, 16.7)
          ..lineTo(19.7, 16.7)
          ..close();
        canvas.drawPath(path, p);
        break;
      case 'leaf':
        final leaf = Path()
          ..moveTo(5, 19)
          ..quadraticBezierTo(5, 8, 19, 8)
          ..quadraticBezierTo(19, 20, 8, 20)
          ..lineTo(5, 20)
          ..close()
          ..moveTo(5, 19)
          ..quadraticBezierTo(10, 14, 15.2, 10.2);
        canvas.drawPath(leaf, p);
        break;
      case 'compass':
        canvas.drawCircle(const Offset(12, 12), 7.6, p);
        final needle = Path()
          ..moveTo(12, 6.6)
          ..lineTo(14, 12)
          ..lineTo(12, 17.4)
          ..lineTo(10, 12)
          ..close();
        canvas.drawPath(needle, p);
        break;
      case 'bars':
        canvas.drawLine(const Offset(6.5, 19.5), const Offset(6.5, 12), p);
        canvas.drawLine(const Offset(12, 19.5), const Offset(12, 5.5), p);
        canvas.drawLine(const Offset(17.5, 19.5), const Offset(17.5, 14.5), p);
        canvas.drawLine(const Offset(4.5, 19.5), const Offset(19.5, 19.5), p);
        break;
      case 'magnifier':
        canvas.drawCircle(const Offset(11, 11), 6.3, p);
        canvas.drawLine(const Offset(15.6, 15.6), const Offset(20, 20), p);
        canvas.drawLine(const Offset(9, 9.4), const Offset(13, 9.4), p);
        canvas.drawLine(const Offset(9, 12.2), const Offset(12.5, 12.2), p);
        break;
      case 'ledger':
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            const Rect.fromLTWH(5, 4.5, 14, 16),
            const Radius.circular(1.5),
          ),
          p,
        );
        final check = Path()
          ..moveTo(8.5, 13.2)
          ..lineTo(10.7, 15.4)
          ..lineTo(15, 11.1);
        canvas.drawPath(check, p);
        break;
      case 'mic':
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            const Rect.fromLTWH(9, 3.5, 6, 10),
            const Radius.circular(3),
          ),
          p,
        );
        canvas.drawArc(
          const Rect.fromLTWH(5.5, 5, 13, 13),
          0,
          3.14159,
          false,
          p,
        );
        canvas.drawLine(const Offset(12, 18), const Offset(12, 20.5), p);
        break;
      default:
        canvas.drawLine(const Offset(12, 4.5), const Offset(12, 19.5), p);
        canvas.drawLine(const Offset(4.5, 12), const Offset(19.5, 12), p);
        canvas.drawLine(const Offset(6.9, 6.9), const Offset(17.1, 17.1), p);
        canvas.drawLine(const Offset(17.1, 6.9), const Offset(6.9, 17.1), p);
        canvas.drawCircle(const Offset(12, 12), 1.6, p);
    }

    canvas.restore();
  }

  @override
  bool shouldRepaint(_GlyphPainter oldDelegate) =>
      oldDelegate.artKey != artKey || oldDelegate.color != color;
}

class GarmentIllustration extends StatelessWidget {
  const GarmentIllustration({super.key, required this.garment, this.size = 72});

  final String garment;
  final double size;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(
        painter: _GarmentPainter(garment: garment, color: context.smar.artInk),
      ),
    );
  }
}

class _GarmentPainter extends CustomPainter {
  const _GarmentPainter({required this.garment, required this.color});

  final String garment;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.width / 64.0, size.height / 64.0);
    final p = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    switch (garment) {
      case 'tee':
        final tee = Path()
          ..moveTo(19, 16)
          ..lineTo(32, 9)
          ..lineTo(45, 16)
          ..lineTo(47, 23)
          ..lineTo(40, 27)
          ..lineTo(40, 53)
          ..lineTo(24, 53)
          ..lineTo(24, 27)
          ..lineTo(17, 23)
          ..close();
        canvas.drawPath(tee, p);
        canvas.drawLine(const Offset(24, 49), const Offset(40, 49), p);
        break;
      case 'shoe':
        canvas.drawRect(const Rect.fromLTWH(12, 44, 36, 6), p);
        final upper = Path()
          ..moveTo(12, 44)
          ..quadraticBezierTo(12, 36, 21, 26)
          ..lineTo(27, 34)
          ..lineTo(40, 40)
          ..lineTo(48, 44);
        canvas.drawPath(upper, p);
        break;
      case 'shirt':
      default:
        final shirt = Path()
          ..moveTo(22, 18)
          ..lineTo(32, 9)
          ..lineTo(42, 18)
          ..lineTo(37.5, 24.5)
          ..lineTo(37.5, 53)
          ..lineTo(26.5, 53)
          ..lineTo(26.5, 24.5)
          ..close();
        canvas.drawPath(shirt, p);
        canvas.drawLine(const Offset(32, 19), const Offset(32, 53), p);
        final dot = Paint()..color = color;
        canvas.drawCircle(const Offset(35, 27), 0.9, dot);
        canvas.drawCircle(const Offset(35, 34), 0.9, dot);
        break;
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_GarmentPainter oldDelegate) =>
      oldDelegate.garment != garment || oldDelegate.color != color;
}

/// Deterministic geometric identity badge matching `composeAvatar` / `fileCoverHTML`.
class IdentityFaceBadge extends StatelessWidget {
  const IdentityFaceBadge({
    super.key,
    required this.seed,
    this.size = 44,
    this.themeOverride,
  });

  final String seed;
  final double size;
  final String? themeOverride;

  static const _faces = [
    'circle',
    'rounded-square',
    'hexagon',
    'shield',
    'droplet',
    'leaf',
    'bolt',
    'book',
  ];
  static const _eyes = ['dot', 'hline', 'vline', 'cross', 'chevron', 'arc'];
  static const _accents = ['triangle', 'square', 'circle', 'dash', 'dot'];
  static const _themes = [
    'slate',
    'ocean',
    'forest',
    'dusk',
    'sand',
    'midnight',
    'moss',
    'flint',
    'pearl',
    'ember',
  ];

  int _hash(String input) {
    var h = 0;
    for (var i = 0; i < input.length; i++) {
      h = ((h << 5) - h + input.codeUnitAt(i)) & 0x7FFFFFFF;
    }
    return h;
  }

  T _pick<T>(List<T> pool, String key) {
    return pool[_hash('${key}smar') % pool.length];
  }

  @override
  Widget build(BuildContext context) {
    final c = context.smar;
    final isBuilder = seed == 'builder';
    final face = isBuilder ? 'hexagon' : _pick(_faces, '$seed-face');
    final eyes = isBuilder ? 'cross' : _pick(_eyes, '$seed-eyes');
    final accent = isBuilder ? 'circle' : _pick(_accents, '$seed-accent');
    final String themeKey = themeOverride ??
        (isBuilder ? 'slate' : _pick<String>(_themes, '$seed-theme'));
    final style = SmarChatIdentityStyle.of(themeKey, isDark: c.isDark);

    return ClipRRect(
      borderRadius: BorderRadius.circular(SmarTheme.radius),
      child: SizedBox(
        width: size,
        height: size,
        child: CustomPaint(
          painter: _IdentityPainter(
            face: face,
            eyes: eyes,
            accent: accent,
            bg: style.identityBg,
            fg: style.identityFg,
            accentColor: style.identityAccent,
          ),
        ),
      ),
    );
  }
}

class _IdentityPainter extends CustomPainter {
  const _IdentityPainter({
    required this.face,
    required this.eyes,
    required this.accent,
    required this.bg,
    required this.fg,
    required this.accentColor,
  });

  final String face;
  final String eyes;
  final String accent;
  final Color bg;
  final Color fg;
  final Color accentColor;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(Offset.zero & size, Paint()..color = bg);
    canvas.save();
    canvas.scale(size.width / 48.0, size.height / 48.0);

    final fgPaint = Paint()..color = fg;
    switch (face) {
      case 'rounded-square':
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            const Rect.fromLTWH(8, 8, 32, 32),
            const Radius.circular(6),
          ),
          fgPaint,
        );
        break;
      case 'hexagon':
      case 'shield':
        final p = Path()
          ..moveTo(24, 6)
          ..lineTo(40, 16)
          ..lineTo(40, 32)
          ..lineTo(24, 42)
          ..lineTo(8, 32)
          ..lineTo(8, 16)
          ..close();
        canvas.drawPath(p, fgPaint);
        break;
      default:
        canvas.drawCircle(const Offset(24, 24), 16, fgPaint);
    }

    final eyePaint = Paint()
      ..color = accentColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.2
      ..strokeCap = StrokeCap.round;
    final eyeFill = Paint()..color = accentColor;

    switch (eyes) {
      case 'hline':
        canvas.drawLine(const Offset(16, 22), const Offset(21, 22), eyePaint);
        canvas.drawLine(const Offset(27, 22), const Offset(32, 22), eyePaint);
        break;
      case 'vline':
        canvas.drawLine(const Offset(19, 19), const Offset(19, 25), eyePaint);
        canvas.drawLine(const Offset(29, 19), const Offset(29, 25), eyePaint);
        break;
      case 'arc':
        canvas.drawArc(
          const Rect.fromLTWH(16, 20, 6, 4),
          3.14,
          3.14,
          false,
          eyePaint,
        );
        canvas.drawArc(
          const Rect.fromLTWH(26, 20, 6, 4),
          3.14,
          3.14,
          false,
          eyePaint,
        );
        break;
      default:
        canvas.drawCircle(const Offset(19, 22), 2.1, eyeFill);
        canvas.drawCircle(const Offset(29, 22), 2.1, eyeFill);
    }

    switch (accent) {
      case 'square':
        canvas.drawRect(const Rect.fromLTWH(34, 6, 8, 8), eyeFill);
        break;
      case 'dash':
        canvas.drawLine(const Offset(32, 9), const Offset(41, 9), eyePaint);
        break;
      default:
        canvas.drawCircle(const Offset(38, 10), 4, eyeFill);
    }

    canvas.restore();
  }

  @override
  bool shouldRepaint(_IdentityPainter oldDelegate) =>
      oldDelegate.face != face ||
      oldDelegate.eyes != eyes ||
      oldDelegate.accent != accent ||
      oldDelegate.bg != bg;
}

class AgentAvatar extends StatelessWidget {
  const AgentAvatar({
    super.key,
    required this.agent,
    this.size = 56,
  });

  final Agent agent;
  final double size;

  @override
  Widget build(BuildContext context) {
    final portrait = agent.portrait;
    if (portrait != null && portrait.isNotEmpty) {
      return ClipRRect(
        borderRadius: BorderRadius.circular(SmarTheme.radius),
        child: SizedBox(
          width: size,
          height: size,
          child: Image.asset(
            'assets/illustrations/$portrait',
            fit: BoxFit.cover,
            excludeFromSemantics: true,
            errorBuilder: (_, _, _) => IdentityFaceBadge(
              seed: agent.id,
              size: size,
              themeOverride: agent.theme,
            ),
          ),
        ),
      );
    }
    return IdentityFaceBadge(
      seed: agent.id,
      size: size,
      themeOverride: agent.theme,
    );
  }
}
