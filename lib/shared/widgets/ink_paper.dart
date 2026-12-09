import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:ppdb_smk/core/constants/app_theme.dart';

class MeridianLines extends StatelessWidget {
  const MeridianLines({super.key, this.color = const Color(0x22B6D344)});

  final Color color;

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: CustomPaint(
        painter: _MeridianPainter(color),
        size: Size.infinite,
      ),
    );
  }
}

class _MeridianPainter extends CustomPainter {
  const _MeridianPainter(this.color);
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;
    final center = Offset(size.width * .72, size.height * .14);
    for (var i = 0; i < 5; i++) {
      canvas.drawArc(
        Rect.fromCenter(
          center: center,
          width: size.width * (1.1 + i * .3),
          height: size.height * 2.2,
        ),
        math.pi * .18,
        math.pi * .88,
        false,
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _MeridianPainter oldDelegate) =>
      oldDelegate.color != color;
}

class InkHeader extends StatelessWidget {
  const InkHeader({
    super.key,
    required this.title,
    this.eyebrow,
    this.subtitle,
    this.leading,
    this.trailing,
    this.padding = const EdgeInsets.fromLTRB(20, 20, 20, 22),
  });

  final String title;
  final String? eyebrow;
  final String? subtitle;
  final Widget? leading;
  final Widget? trailing;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) {
    return Container(
      color: AppColors.ink,
      child: Stack(
        children: [
          const Positioned.fill(child: MeridianLines()),
          SafeArea(
            bottom: false,
            child: Padding(
              padding: padding,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  if (leading != null) ...[leading!, const SizedBox(width: 12)],
                  Expanded(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (eyebrow != null) ...[
                          Text(
                            eyebrow!,
                            style: const TextStyle(
                              color: AppColors.lime,
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(height: 5),
                        ],
                        Text(title,
                            style: AppTheme.display(color: AppColors.onInk)),
                        if (subtitle != null) ...[
                          const SizedBox(height: 6),
                          Text(
                            subtitle!,
                            style: const TextStyle(
                              color: AppColors.onInkMuted,
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  if (trailing != null) ...[
                    const SizedBox(width: 8),
                    trailing!,
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class PaperCard extends StatelessWidget {
  const PaperCard({super.key, required this.child, this.padding, this.margin});

  final Widget child;
  final EdgeInsets? padding;
  final EdgeInsets? margin;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: margin ?? const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      padding: padding ?? const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        border: Border.all(color: AppColors.divider),
        borderRadius: BorderRadius.circular(8),
      ),
      child: child,
    );
  }
}

class DocumentTitle extends StatelessWidget {
  const DocumentTitle(this.title, {super.key, this.subtitle});

  final String title;
  final String? subtitle;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(18, 22, 18, 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: AppTheme.display(size: 21)),
          if (subtitle != null) ...[
            const SizedBox(height: 4),
            Text(
              subtitle!,
              style:
                  const TextStyle(color: AppColors.textSecondary, fontSize: 12),
            ),
            const SizedBox(height: 5),
            const SizedBox(
                width: 94,
                child: Divider(color: AppColors.accent, thickness: 3)),
          ],
        ],
      ),
    );
  }
}

class InkStamp extends StatelessWidget {
  const InkStamp({super.key, this.label = 'TERVERIFIKASI', this.size = 100});

  final String label;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Transform.rotate(
      angle: -.14,
      child: Container(
        width: size,
        height: size,
        padding: EdgeInsets.all(size * .08),
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          border: Border.all(color: AppColors.primary, width: 1.7),
        ),
        child: Container(
          alignment: Alignment.center,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(color: AppColors.primary, width: .8),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text('PPDB',
                  style: TextStyle(
                      fontSize: size * .085,
                      height: 1,
                      color: AppColors.primary)),
              Text(
                label,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: size * .105,
                  fontWeight: FontWeight.bold,
                  color: AppColors.primary,
                ),
              ),
              Icon(Icons.draw_outlined,
                  size: size * .20, color: AppColors.primary),
              Text(
                'NUSANTARA 1',
                textAlign: TextAlign.center,
                style: TextStyle(
                    fontSize: size * .06, height: 1, color: AppColors.primary),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class LoadingMessage extends StatelessWidget {
  const LoadingMessage({super.key, this.message = 'Memuat data PPDB...'});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(
                width: 28, height: 28, child: CircularProgressIndicator()),
            const SizedBox(height: 14),
            Text(message,
                style: const TextStyle(color: AppColors.textSecondary)),
          ],
        ),
      ),
    );
  }
}
