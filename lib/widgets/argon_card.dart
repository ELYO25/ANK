import 'dart:ui';
import 'package:flutter/material.dart';
import '../core/theme.dart';

// ════════════════════════════════════════════════════════════════
// ARGON STAT CARD
// ════════════════════════════════════════════════════════════════
class ArgonStatCard extends StatelessWidget {
  final String   title;
  final String   value;
  final String?  subtitle;
  final IconData icon;
  final Gradient gradient;

  const ArgonStatCard({
    super.key,
    required this.title,
    required this.value,
    this.subtitle,
    required this.icon,
    required this.gradient,
  });

  @override
  Widget build(BuildContext context) {
    final w       = MediaQuery.of(context).size.width;
    final isSmall = w < 380;
    return Container(
      decoration: BoxDecoration(
        gradient:     gradient,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color:      Colors.black.withValues(alpha: 0.12),
            blurRadius: 8,
            offset:     const Offset(0, 4),
          ),
        ],
      ),
      padding: EdgeInsets.symmetric(
          horizontal: isSmall ? 8.0 : 10.0,
          vertical:   isSmall ? 8.0 : 10.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width:  isSmall ? 32.0 : 36.0,
                height: isSmall ? 32.0 : 36.0,
                decoration: BoxDecoration(
                  color:        Colors.white.withValues(alpha: 0.25),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(icon,
                    color: Colors.white, size: isSmall ? 18.0 : 22.0),
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  title,
                  style: TextStyle(
                    color:      Colors.white.withValues(alpha: 0.9),
                    fontSize:   isSmall ? 9.0 : 10.0,
                    fontWeight: FontWeight.w500,
                  ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            value,
            style: TextStyle(
              color:      Colors.white,
              fontSize:   isSmall ? 13.0 : 15.0,
              fontWeight: FontWeight.w800,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          if (subtitle != null) ...[
            const SizedBox(height: 2),
            Text(
              subtitle!,
              style: TextStyle(
                color:    Colors.white.withValues(alpha: 0.75),
                fontSize: isSmall ? 8.0 : 9.0,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ],
      ),
    );
  }
}

// ════════════════════════════════════════════════════════════════
// ARGON CARD — utilisé par Articles, Clients, Stocks...
// ════════════════════════════════════════════════════════════════
class ArgonCard extends StatelessWidget {
  final Widget       child;
  final EdgeInsets?  padding;
  final EdgeInsets?  margin;
  final Gradient?    gradient;
  final VoidCallback? onTap;
  final Color?       color;

  const ArgonCard({
    super.key,
    required this.child,
    this.padding,
    this.margin,
    this.gradient,
    this.onTap,
    this.color,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: margin ??
            const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
        decoration: BoxDecoration(
          color:        gradient == null ? (color ?? Colors.white) : null,
          gradient:     gradient,
          borderRadius: BorderRadius.circular(12),
          boxShadow: [
            BoxShadow(
              color:      Colors.black.withValues(alpha: 0.06),
              blurRadius: 8,
              offset:     const Offset(0, 2),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(12),
          child: Padding(
            padding: padding ?? const EdgeInsets.all(16),
            child:   child,
          ),
        ),
      ),
    );
  }
}

// ════════════════════════════════════════════════════════════════
// GLASS CARD — utilisé par le dashboard glass
// ════════════════════════════════════════════════════════════════
class GlassCard extends StatelessWidget {
  final Widget             child;
  final double             borderRadius;
  final EdgeInsetsGeometry padding;
  final double?            width;
  final double?            height;
  final VoidCallback?      onTap;

  const GlassCard({
    super.key,
    required this.child,
    this.borderRadius = 20,
    this.padding      = const EdgeInsets.all(14),
    this.width,
    this.height,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(borderRadius),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
          child: Container(
            width:   width,
            height:  height,
            padding: padding,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(borderRadius),
              border: Border.all(
                  color: Colors.white.withValues(alpha: 0.18)),
              gradient: LinearGradient(
                begin:  Alignment.topLeft,
                end:    Alignment.bottomRight,
                colors: [
                  Colors.white.withValues(alpha: 0.13),
                  Colors.white.withValues(alpha: 0.04),
                ],
              ),
            ),
            child: child,
          ),
        ),
      ),
    );
  }
}

// ════════════════════════════════════════════════════════════════
// SECTION HEADER
// ════════════════════════════════════════════════════════════════
class ArgonSectionHeader extends StatelessWidget {
  final String        title;
  final String?       actionLabel;
  final VoidCallback? onAction;

  const ArgonSectionHeader({
    super.key,
    required this.title,
    this.actionLabel,
    this.onAction,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
      child: Row(
        children: [
          Text(title, style: ArgonTextStyles.heading3),
          const Spacer(),
          if (actionLabel != null)
            GestureDetector(
              onTap: onAction,
              child: Text(
                actionLabel!,
                style: const TextStyle(
                  color:      ArgonColors.primary,
                  fontSize:   12,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

// ════════════════════════════════════════════════════════════════
// BADGE
// ════════════════════════════════════════════════════════════════
class ArgonBadge extends StatelessWidget {
  final String label;
  final Color  color;

  const ArgonBadge({super.key, required this.label, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color:        color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(20),
        border:       Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Text(
        label,
        style: TextStyle(
          color:      color,
          fontSize:   10,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

// ════════════════════════════════════════════════════════════════
// EMPTY STATE
// ════════════════════════════════════════════════════════════════
class ArgonEmptyState extends StatelessWidget {
  final IconData      icon;
  final String        message;
  final String?       actionLabel;
  final VoidCallback? onAction;

  const ArgonEmptyState({
    super.key,
    required this.icon,
    required this.message,
    this.actionLabel,
    this.onAction,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 64, color: ArgonColors.light),
            const SizedBox(height: 16),
            Text(
              message,
              textAlign: TextAlign.center,
              style: const TextStyle(
                  color: ArgonColors.secondary, fontSize: 14),
            ),
            if (actionLabel != null && onAction != null) ...[
              const SizedBox(height: 20),
              ElevatedButton(
                  onPressed: onAction,
                  child:     Text(actionLabel!)),
            ],
          ],
        ),
      ),
    );
  }
}

// ═════════════���══════════════════════════════════════════════════
// LOADING
// ════════════════════════════════════════════════════════════════
class ArgonLoading extends StatelessWidget {
  const ArgonLoading({super.key});

  @override
  Widget build(BuildContext context) {
    return const Center(
      child: CircularProgressIndicator(color: ArgonColors.primary),
    );
  }
}

// ════════════════════════════════════════════════════════════════
// HELPERS GLOBAUX
// ════════════════════════════════════════════════════════════════
String formatAriary(double val) {
  if (val >= 1000000) return '${(val / 1000000).toStringAsFixed(1)}M Ar';
  if (val >= 1000)    return '${(val / 1000).toStringAsFixed(0)}K Ar';
  return '${val.toStringAsFixed(0)} Ar';
}

// 400000 -> "400.000 Ar" (montant complet, sans abréviation)
String formatAriaryComplet(double val) {
  final n = val.round().abs().toString();
  final buf = StringBuffer();
  for (int i = 0; i < n.length; i++) {
    if (i > 0 && (n.length - i) % 3 == 0) buf.write('.');
    buf.write(n[i]);
  }
  return '${val < 0 ? '-' : ''}$buf Ar';
}

Future<bool?> showArgonConfirm(
    BuildContext context, {
      required String title,
      required String message,
      String confirmLabel = 'Supprimer',
      Color  confirmColor = ArgonColors.danger,
    }) {
  return showDialog<bool>(
    context: context,
    builder: (_) => AlertDialog(
      shape:   RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      title:   Text(title,   style: ArgonTextStyles.heading2),
      content: Text(message, style: ArgonTextStyles.body),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, false),
          child: const Text('Annuler',
              style: TextStyle(color: ArgonColors.secondary)),
        ),
        ElevatedButton(
          style:     ElevatedButton.styleFrom(backgroundColor: confirmColor),
          onPressed: () => Navigator.pop(context, true),
          child: Text(confirmLabel,
              style: const TextStyle(color: Colors.white)),
        ),
      ],
    ),
  );
}

void showArgonSnackbar(
    BuildContext context,
    String message, {
      bool isSuccess = false,
      bool isError   = false,
    }) {
  final color = isSuccess
      ? ArgonColors.success
      : isError
      ? ArgonColors.danger
      : ArgonColors.primary;
  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(
      content: Text(message,
          style: const TextStyle(color: Colors.white, fontSize: 13)),
      backgroundColor: color,
      behavior:        SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      duration: const Duration(seconds: 2),
    ),
  );
}