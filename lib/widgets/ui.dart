import 'package:flutter/material.dart';

import '../theme.dart';
import '../utils.dart';

enum BtnKind { primary, accent, outline, danger, success }

class Btn extends StatelessWidget {
  final String text;
  final VoidCallback? onPressed;
  final BtnKind kind;
  final bool loading;
  final bool small;
  final bool expand;
  const Btn(this.text, {super.key, this.onPressed, this.kind = BtnKind.primary, this.loading = false, this.small = false, this.expand = true});

  @override
  Widget build(BuildContext context) {
    final bg = switch (kind) {
      BtnKind.primary => C.primary,
      BtnKind.accent => C.accent,
      BtnKind.danger => C.danger,
      BtnKind.success => C.success,
      BtnKind.outline => Colors.white,
    };
    final fg = kind == BtnKind.outline ? C.primary : Colors.white;
    final child = loading
        ? SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2.5, color: fg))
        : Text(text, textAlign: TextAlign.center, style: TextStyle(fontWeight: FontWeight.w700, fontSize: small ? 13 : 15));
    final grad = switch (kind) {
      BtnKind.primary => C.brand,
      BtnKind.accent => C.goldGrad,
      _ => null,
    };
    final radius = BorderRadius.circular(small ? 12 : 16);
    final btn = ElevatedButton(
      onPressed: loading ? null : onPressed,
      style: ElevatedButton.styleFrom(
        backgroundColor: grad != null ? Colors.transparent : bg,
        shadowColor: Colors.transparent,
        foregroundColor: fg,
        disabledForegroundColor: fg,
        disabledBackgroundColor: grad != null ? Colors.transparent : bg.withValues(alpha: 0.6),
        elevation: 0,
        padding: EdgeInsets.zero,
        minimumSize: Size(0, small ? 38 : 52),
        shape: RoundedRectangleBorder(
          borderRadius: radius,
          side: kind == BtnKind.outline ? const BorderSide(color: C.primary, width: 1.5) : BorderSide.none,
        ),
      ),
      child: Ink(
        decoration: BoxDecoration(
          gradient: grad,
          borderRadius: radius,
          boxShadow: grad != null && onPressed != null && !small
              ? [BoxShadow(color: (kind == BtnKind.accent ? C.accent : C.primary).withValues(alpha: 0.30), blurRadius: 14, offset: const Offset(0, 5))]
              : null,
        ),
        child: Opacity(
          opacity: onPressed == null && !loading ? 0.55 : 1,
          child: Container(
            constraints: BoxConstraints(minHeight: small ? 38 : 52),
            alignment: Alignment.center,
            padding: EdgeInsets.symmetric(vertical: small ? 8 : 14, horizontal: small ? 14 : 18),
            child: child,
          ),
        ),
      ),
    );
    if (small || !expand) return btn;
    return Padding(padding: const EdgeInsets.symmetric(vertical: 5), child: SizedBox(width: double.infinity, child: btn));
  }
}

class Field extends StatelessWidget {
  final String? label;
  final String? hint;
  final TextEditingController controller;
  final TextInputType? keyboard;
  final bool multiline;
  final bool obscure;
  final ValueChanged<String>? onChanged;
  const Field({super.key, this.label, this.hint, required this.controller, this.keyboard, this.multiline = false, this.obscure = false, this.onChanged});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        if (label != null) Label(label!),
        TextField(
          controller: controller,
          keyboardType: multiline ? TextInputType.multiline : keyboard,
          obscureText: obscure,
          minLines: multiline ? 3 : 1,
          maxLines: multiline ? 6 : 1,
          onChanged: onChanged,
          decoration: InputDecoration(
            hintText: hint,
            hintStyle: const TextStyle(color: Color(0xFFB3A3AD)),
            filled: true,
            fillColor: Colors.white,
            isDense: true,
            contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: C.border)),
            enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: C.border)),
            focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: C.primary, width: 2)),
          ),
        ),
      ]),
    );
  }
}

class Label extends StatelessWidget {
  final String text;
  const Label(this.text, {super.key});
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 6),
        child: Text(text, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: C.text)),
      );
}

class TitleText extends StatelessWidget {
  final String text;
  const TitleText(this.text, {super.key});
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 6),
        child: Text(text, style: const TextStyle(fontSize: 23, fontWeight: FontWeight.w900, color: C.text, letterSpacing: -0.4)),
      );
}

class Muted extends StatelessWidget {
  final String text;
  final double size;
  const Muted(this.text, {super.key, this.size = 14});
  @override
  Widget build(BuildContext context) => Text(text, style: TextStyle(color: C.muted, fontSize: size));
}

class CardBox extends StatelessWidget {
  final Widget child;
  final VoidCallback? onTap;
  final EdgeInsets padding;
  final Color color;
  final EdgeInsets margin;
  const CardBox({super.key, required this.child, this.onTap, this.padding = const EdgeInsets.all(14), this.color = Colors.white, this.margin = const EdgeInsets.only(bottom: 12)});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: margin,
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(20),
        boxShadow: C.shadow,
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(20),
        clipBehavior: Clip.antiAlias,
        child: InkWell(onTap: onTap, child: Padding(padding: padding, child: child)),
      ),
    );
  }
}

class SelChip extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback? onTap;
  final bool disabled;
  const SelChip(this.label, {super.key, this.selected = false, this.onTap, this.disabled = false});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(right: 8, bottom: 8),
      child: Opacity(
        opacity: disabled ? 0.35 : 1,
        child: InkWell(
          borderRadius: BorderRadius.circular(20),
          onTap: disabled ? null : onTap,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 9),
            decoration: BoxDecoration(
              gradient: selected ? C.brand : null,
              color: selected ? null : Colors.white,
              borderRadius: BorderRadius.circular(22),
              border: Border.all(color: selected ? Colors.transparent : C.border),
              boxShadow: selected ? [BoxShadow(color: C.primary.withValues(alpha: 0.25), blurRadius: 10, offset: const Offset(0, 4))] : null,
            ),
            child: Text(
              label,
              style: TextStyle(
                color: selected ? Colors.white : C.text,
                fontWeight: FontWeight.w600,
                fontSize: 13,
                decoration: disabled ? TextDecoration.lineThrough : null,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class PhotoBox extends StatelessWidget {
  final String? uri;
  final double? width;
  final double? height;
  final double radius;
  final double? aspectRatio;
  final bool expand; // remplit tout l'espace disponible
  final String? placeholderEmoji; // dessin affiché tant que la photo manque
  const PhotoBox(this.uri, {super.key, this.width, this.height, this.radius = 0, this.aspectRatio, this.expand = false, this.placeholderEmoji});

  @override
  Widget build(BuildContext context) {
    final placeholder = Container(
      width: width,
      height: height,
      alignment: const Alignment(0, -0.25),
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFFFBE3EF), Color(0xFFF0C9DD)],
        ),
      ),
      child: Text(placeholderEmoji ?? '💇🏾‍♀️', style: const TextStyle(fontSize: 40)),
    );
    // Photo du catalogue général, rangée dans l'APK : "asset:assets/catalogue/…"
    final asset = assetPath(uri);
    final bytes = asset == null ? photoBytes(uri) : null;
    Widget inner = asset != null
        ? Image.asset(asset, fit: BoxFit.cover, width: width, height: height, errorBuilder: (_, __, ___) => placeholder)
        : bytes != null
            ? Image.memory(bytes, fit: BoxFit.cover, gaplessPlayback: true, width: width, height: height)
            : placeholder;
    if (expand) return ClipRRect(borderRadius: BorderRadius.circular(radius), child: SizedBox.expand(child: inner));
    if (aspectRatio != null) inner = AspectRatio(aspectRatio: aspectRatio!, child: inner);
    return ClipRRect(borderRadius: BorderRadius.circular(radius), child: SizedBox(width: width, height: height, child: inner));
  }
}

/// Chemin d'une photo du catalogue rangée dans l'APK, ou null.
String? assetPath(String? uri) => uri != null && uri.startsWith('asset:') ? uri.substring(6) : null;

void zoomPhoto(BuildContext context, String? uri) {
  final asset = assetPath(uri);
  final bytes = asset == null ? photoBytes(uri) : null;
  if (asset == null && bytes == null) return;
  final img = asset != null
      ? Image.asset(asset, fit: BoxFit.contain, errorBuilder: (_, __, ___) => const SizedBox())
      : Image.memory(bytes!, fit: BoxFit.contain);
  showDialog(
    context: context,
    builder: (c) => GestureDetector(
      onTap: () => Navigator.pop(c),
      child: Dialog.fullscreen(
        backgroundColor: Colors.black87,
        child: InteractiveViewer(child: Center(child: img)),
      ),
    ),
  );
}

class Badge2 extends StatelessWidget {
  final String label;
  final Color color;
  const Badge2(this.label, {super.key, this.color = C.primary});
  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
        decoration: BoxDecoration(color: color.withValues(alpha: 0.13), borderRadius: BorderRadius.circular(10)),
        child: Text(label, style: TextStyle(color: color, fontWeight: FontWeight.w700, fontSize: 12)),
      );
}

class EmptyState extends StatelessWidget {
  final String text;
  const EmptyState(this.text, {super.key});
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.all(30),
        child: Column(children: [
          Container(
            width: 76,
            height: 76,
            alignment: Alignment.center,
            decoration: const BoxDecoration(color: C.pink, shape: BoxShape.circle),
            child: const Text('✂️', style: TextStyle(fontSize: 34)),
          ),
          const SizedBox(height: 8),
          Text(text, textAlign: TextAlign.center, style: const TextStyle(color: C.muted)),
        ]),
      );
}

class Loading extends StatelessWidget {
  const Loading({super.key});
  @override
  Widget build(BuildContext context) =>
      const Scaffold(body: Center(child: CircularProgressIndicator(color: C.primary)));
}

class MenuTile extends StatelessWidget {
  final String icon;
  final String title;
  final String? sub;
  final VoidCallback onTap;
  final Color? color;
  const MenuTile({super.key, required this.icon, required this.title, this.sub, required this.onTap, this.color});

  @override
  Widget build(BuildContext context) {
    return CardBox(
      margin: const EdgeInsets.only(bottom: 10),
      onTap: onTap,
      child: Row(children: [
        Container(
          width: 44,
          height: 44,
          margin: const EdgeInsets.only(right: 12),
          alignment: Alignment.center,
          decoration: BoxDecoration(color: C.pink, borderRadius: BorderRadius.circular(14)),
          child: Text(icon, style: const TextStyle(fontSize: 22)),
        ),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(title, style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15, color: color ?? C.text)),
            if (sub != null) Padding(padding: const EdgeInsets.only(top: 2), child: Muted(sub!, size: 12)),
          ]),
        ),
        const Icon(Icons.chevron_right_rounded, color: C.primary),
      ]),
    );
  }
}

class StatBox extends StatelessWidget {
  final String label;
  final String value;
  final Color color;
  const StatBox(this.label, this.value, {super.key, this.color = C.text});
  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(18), boxShadow: C.shadow),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(label, style: const TextStyle(color: C.muted, fontSize: 12, fontWeight: FontWeight.w600)),
          const SizedBox(height: 6),
          Text(value, style: TextStyle(color: color, fontWeight: FontWeight.w900, fontSize: 20, letterSpacing: -0.3)),
        ]),
      );
}

/// Grille de 2 colonnes simple (sans défilement propre)
class TwoCols extends StatelessWidget {
  final List<Widget> children;
  final double gap;
  const TwoCols({super.key, required this.children, this.gap = 8});
  @override
  Widget build(BuildContext context) {
    final rows = <Widget>[];
    for (var i = 0; i < children.length; i += 2) {
      rows.add(Padding(
        padding: EdgeInsets.only(bottom: gap),
        child: IntrinsicHeight(
          child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Expanded(child: children[i]),
            SizedBox(width: gap),
            Expanded(child: i + 1 < children.length ? children[i + 1] : const SizedBox()),
          ]),
        ),
      ));
    }
    return Column(children: rows);
  }
}

/// Fenêtre du bas avec contenu défilant
Future<T?> bottomForm<T>(BuildContext context, Widget Function(BuildContext, StateSetter) builder) {
  return showModalBottomSheet<T>(
    context: context,
    isScrollControlled: true,
    backgroundColor: C.bg,
    showDragHandle: true,
    shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
    builder: (c) => Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.of(c).viewInsets.bottom),
      child: StatefulBuilder(
        builder: (c2, setS) => SingleChildScrollView(padding: const EdgeInsets.all(20), child: builder(c2, setS)),
      ),
    ),
  );
}


/// En-tête en dégradé de la marque, arrondi en bas.
class BrandHeader extends StatelessWidget {
  final Widget child;
  final EdgeInsets padding;
  const BrandHeader({super.key, required this.child, this.padding = const EdgeInsets.fromLTRB(20, 18, 20, 26)});
  @override
  Widget build(BuildContext context) => Container(
        decoration: const BoxDecoration(
          gradient: C.brand,
          borderRadius: BorderRadius.vertical(bottom: Radius.circular(30)),
        ),
        child: Stack(children: [
          Positioned(right: -40, top: -50, child: _bubble(170, 0.08)),
          Positioned(left: -30, bottom: -60, child: _bubble(140, 0.06)),
          Padding(padding: padding, child: child),
        ]),
      );
  static Widget _bubble(double s, double a) => Container(
        width: s,
        height: s,
        decoration: BoxDecoration(shape: BoxShape.circle, color: Colors.white.withValues(alpha: a)),
      );
}

/// Grande carte d'action avec icône (catalogue, essayage…).
class FeatureCard extends StatelessWidget {
  final String emoji;
  final Widget? leading;
  final String title;
  final String sub;
  final VoidCallback onTap;
  final bool dark;
  const FeatureCard({super.key, required this.emoji, this.leading, required this.title, required this.sub, required this.onTap, this.dark = false});
  @override
  Widget build(BuildContext context) => Container(
        margin: const EdgeInsets.only(bottom: 12),
        decoration: BoxDecoration(
          gradient: dark ? C.brand : null,
          color: dark ? null : Colors.white,
          borderRadius: BorderRadius.circular(22),
          boxShadow: C.shadow,
        ),
        child: Material(
          color: Colors.transparent,
          borderRadius: BorderRadius.circular(22),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Row(children: [
                Container(
                  width: 54,
                  height: 54,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: dark ? Colors.white.withValues(alpha: 0.16) : C.pink,
                    borderRadius: BorderRadius.circular(18),
                  ),
                  child: leading ?? Text(emoji, style: const TextStyle(fontSize: 28)),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(title, style: TextStyle(fontWeight: FontWeight.w900, fontSize: 15.5, color: dark ? Colors.white : C.text)),
                    const SizedBox(height: 2),
                    Text(sub, style: TextStyle(fontSize: 12.5, color: dark ? Colors.white70 : C.muted)),
                  ]),
                ),
                Container(
                  width: 32,
                  height: 32,
                  decoration: BoxDecoration(color: dark ? Colors.white : C.pink, shape: BoxShape.circle),
                  child: const Icon(Icons.arrow_forward_rounded, size: 18, color: C.primary),
                ),
              ]),
            ),
          ),
        ),
      );
}
