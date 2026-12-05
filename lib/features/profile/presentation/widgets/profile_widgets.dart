import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:mm/features/auth/presentation/widgets/auth_widgets.dart';
import 'package:mm/features/community/presentation/widgets/post_card.dart'
    show AuthorAvatar;
import 'package:mm/features/outfits/presentation/widgets/outfit_ui.dart';
import 'package:mm/features/profile/data/datasources/profile_extras_data_source.dart';

/// Glass text field with a small caps label (supports multiline and prefix).
class GlassTextField extends StatelessWidget {
  final String? label;
  final String hint;
  final TextEditingController controller;
  final int maxLines;
  final int? maxLength;
  final IconData? prefixIcon;
  final String? prefixText;
  final bool obscureText;
  final TextInputType? keyboardType;
  final TextInputAction? textInputAction;
  final ValueChanged<String>? onChanged;

  const GlassTextField({
    super.key,
    this.label,
    required this.hint,
    required this.controller,
    this.maxLines = 1,
    this.maxLength,
    this.prefixIcon,
    this.prefixText,
    this.obscureText = false,
    this.keyboardType,
    this.textInputAction,
    this.onChanged,
  });

  OutlineInputBorder _border(Color c, [double w = 1]) => OutlineInputBorder(
    borderRadius: BorderRadius.circular(18),
    borderSide: BorderSide(color: c, width: w),
  );

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (label != null) ...[
          Text(
            label!.toUpperCase(),
            style: const TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              letterSpacing: 1.2,
              color: AuthColors.muted,
            ),
          ),
          const SizedBox(height: 8),
        ],
        TextField(
          controller: controller,
          maxLines: maxLines,
          maxLength: maxLength,
          obscureText: obscureText,
          keyboardType: keyboardType,
          textInputAction: textInputAction,
          onChanged: onChanged,
          autocorrect: false,
          cursorColor: AuthColors.ink,
          style: const TextStyle(fontSize: 15.5, color: AuthColors.ink),
          decoration: InputDecoration(
            hintText: hint,
            hintStyle: TextStyle(color: AuthColors.muted.withValues(alpha: 0.65)),
            counterText: '',
            prefixIcon: prefixIcon == null
                ? null
                : Icon(prefixIcon, size: 20, color: AuthColors.muted),
            prefixText: prefixText,
            prefixStyle: const TextStyle(
              fontSize: 15.5,
              fontWeight: FontWeight.w600,
              color: AuthColors.muted,
            ),
            filled: true,
            fillColor: Colors.white.withValues(alpha: 0.7),
            contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
            border: _border(Colors.white),
            enabledBorder: _border(Colors.white.withValues(alpha: 0.95)),
            focusedBorder: _border(AuthColors.ink, 1.3),
          ),
        ),
      ],
    );
  }
}

/// Glass pill switch: glossy black when on.
class GlassSwitch extends StatelessWidget {
  final bool value;
  final ValueChanged<bool> onChanged;

  const GlassSwitch({super.key, required this.value, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () {
        HapticFeedback.selectionClick();
        onChanged(!value);
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 250),
        width: 52,
        height: 30,
        padding: const EdgeInsets.all(3),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(15),
          color: value ? AuthColors.ink : AuthColors.ink.withValues(alpha: 0.14),
          boxShadow: value
              ? [
            BoxShadow(
              color: AuthColors.violetGlow.withValues(alpha: 0.4),
              blurRadius: 12,
              offset: const Offset(0, 4),
            ),
          ]
              : null,
        ),
        child: AnimatedAlign(
          duration: const Duration(milliseconds: 250),
          curve: Curves.easeOutBack,
          alignment: value ? Alignment.centerRight : Alignment.centerLeft,
          child: Container(
            width: 24,
            height: 24,
            decoration: const BoxDecoration(
              color: Colors.white,
              shape: BoxShape.circle,
              boxShadow: [BoxShadow(color: Color(0x33000000), blurRadius: 4)],
            ),
          ),
        ),
      ),
    );
  }
}

/// Big glass row used in bottom sheets (icon + title + subtitle).
class GlassOptionTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final String? subtitle;
  final VoidCallback onTap;
  final bool destructive;

  const GlassOptionTile({
    super.key,
    required this.icon,
    required this.title,
    required this.onTap,
    this.subtitle,
    this.destructive = false,
  });

  @override
  Widget build(BuildContext context) {
    final color = destructive ? AuthColors.error : AuthColors.ink;
    return OutfitPressable(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: outfitGlass(radius: 22),
        child: Row(
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: color.withValues(alpha: 0.08),
              ),
              child: Icon(icon, color: color, size: 22),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: color,
                    ),
                  ),
                  if (subtitle != null)
                    Text(
                      subtitle!,
                      style: const TextStyle(fontSize: 12.5, color: AuthColors.muted),
                    ),
                ],
              ),
            ),
            Icon(Icons.chevron_right_rounded, color: color.withValues(alpha: 0.5)),
          ],
        ),
      ),
    );
  }
}

class ProfileStat {
  final String label;
  final int? value;
  final VoidCallback? onTap;
  const ProfileStat(this.label, this.value, {this.onTap});
}

class ProfileStatsPanel extends StatelessWidget {
  final List<ProfileStat> stats;
  const ProfileStatsPanel({super.key, required this.stats});

  @override
  Widget build(BuildContext context) {
    return GlassPanel(
      radius: 28,
      padding: const EdgeInsets.symmetric(vertical: 18),
      child: Row(
        children: [
          for (var i = 0; i < stats.length; i++) ...[
            Expanded(
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: stats[i].onTap == null
                    ? null
                    : () {
                  HapticFeedback.selectionClick();
                  stats[i].onTap!();
                },
                child: Column(
                  children: [
                    stats[i].value == null
                        ? const Text(
                      '–',
                      style: TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w800,
                        color: AuthColors.ink,
                      ),
                    )
                        : TweenAnimationBuilder<int>(
                      tween: IntTween(begin: 0, end: stats[i].value!),
                      duration: const Duration(milliseconds: 700),
                      curve: Curves.easeOutCubic,
                      builder: (context, v, _) => Text(
                        '$v',
                        style: const TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.w800,
                          color: AuthColors.ink,
                        ),
                      ),
                    ),
                    const SizedBox(height: 2),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          stats[i].label.toUpperCase(),
                          style: const TextStyle(
                            fontSize: 10.5,
                            fontWeight: FontWeight.w600,
                            letterSpacing: 1.1,
                            color: AuthColors.muted,
                          ),
                        ),
                        if (stats[i].onTap != null)
                          const Icon(
                            Icons.chevron_right_rounded,
                            size: 14,
                            color: AuthColors.muted,
                          ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            if (i < stats.length - 1)
              Container(
                width: 1,
                height: 34,
                color: AuthColors.ink.withValues(alpha: 0.1),
              ),
          ],
        ],
      ),
    );
  }
}

class SocialChip extends StatelessWidget {
  final IconData icon;
  final String label;
  final String url;

  const SocialChip({
    super.key,
    required this.icon,
    required this.label,
    required this.url,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () {
        Clipboard.setData(ClipboardData(text: url));
        HapticFeedback.selectionClick();
        showAuthError(context, 'Link copied');
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: outfitGlass(radius: 18),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 15, color: AuthColors.ink),
            const SizedBox(width: 6),
            Flexible(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                  color: AuthColors.ink,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Banner + overlapping avatar + name, handle, bio and social links.
/// Used by both the own profile and other people's profiles.
class ProfileHero extends StatelessWidget {
  final String? bannerUrl;
  final String? avatarUrl;
  final String? name;
  final String? username;
  final ProfileExtras? extras;
  final bool isPrivate;
  final Widget? leading;
  final Widget? trailing;
  final VoidCallback? onEditBanner;
  final VoidCallback? onEditAvatar;
  final bool uploadingBanner;
  final bool uploadingAvatar;

  const ProfileHero({
    super.key,
    this.bannerUrl,
    this.avatarUrl,
    this.name,
    this.username,
    this.extras,
    this.isPrivate = false,
    this.leading,
    this.trailing,
    this.onEditBanner,
    this.onEditAvatar,
    this.uploadingBanner = false,
    this.uploadingAvatar = false,
  });

  static const double _bannerH = 176;
  static const double _avatar = 120;

  Widget _bannerFallback() => Container(
    decoration: const BoxDecoration(
      gradient: LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [AuthColors.lilac, AuthColors.pink, AuthColors.sky],
      ),
    ),
    child: Stack(
      children: [
        Positioned(
          left: 38,
          top: 36,
          child: Icon(
            Icons.auto_awesome_rounded,
            size: 22,
            color: Colors.white.withValues(alpha: 0.85),
          ),
        ),
        Positioned(
          right: 64,
          top: 64,
          child: Icon(
            Icons.star_rounded,
            size: 14,
            color: Colors.white.withValues(alpha: 0.8),
          ),
        ),
        Positioned(
          left: 130,
          bottom: 38,
          child: Icon(
            Icons.auto_awesome_rounded,
            size: 12,
            color: Colors.white.withValues(alpha: 0.7),
          ),
        ),
      ],
    ),
  );

  Widget _banner() {
    final has = bannerUrl != null && bannerUrl!.isNotEmpty;
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(32),
        boxShadow: const [
          BoxShadow(color: Color(0x225B3FA0), blurRadius: 30, offset: Offset(0, 14)),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(32),
        child: Stack(
          fit: StackFit.expand,
          children: [
            if (has)
              CachedNetworkImage(
                imageUrl: bannerUrl!,
                fit: BoxFit.cover,
                placeholder: (_, __) => _bannerFallback(),
                errorWidget: (_, __, ___) => _bannerFallback(),
              )
            else
              _bannerFallback(),
            if (uploadingBanner)
              Container(
                color: Colors.black.withValues(alpha: 0.35),
                child: const Center(
                  child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2.5),
                ),
              ),
          ],
        ),
      ),
    );
  }

  String _prettySite(String s) =>
      s.replaceFirst(RegExp(r'^https?://'), '').replaceFirst(RegExp(r'/$'), '');

  List<Widget> _socials() {
    final e = extras;
    if (e == null) return const [];
    return [
      if (e.instagram != null)
        SocialChip(
          icon: Icons.photo_camera_outlined,
          label: '@${e.instagram}',
          url: 'https://instagram.com/${e.instagram}',
        ),
      if (e.tiktok != null)
        SocialChip(
          icon: Icons.music_note_rounded,
          label: '@${e.tiktok}',
          url: 'https://www.tiktok.com/@${e.tiktok}',
        ),
      if (e.pinterest != null)
        SocialChip(
          icon: Icons.push_pin_outlined,
          label: e.pinterest!,
          url: 'https://pinterest.com/${e.pinterest}',
        ),
      if (e.website != null)
        SocialChip(
          icon: Icons.language_rounded,
          label: _prettySite(e.website!),
          url: e.website!.startsWith('http') ? e.website! : 'https://${e.website}',
        ),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final bio = extras?.bio;
    final socials = _socials();

    return Column(
      children: [
        SizedBox(
          height: _bannerH + _avatar / 2,
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              Positioned(
                top: 0,
                left: 0,
                right: 0,
                height: _bannerH,
                child: _banner(),
              ),
              if (leading != null) Positioned(top: 12, left: 12, child: leading!),
              if (trailing != null) Positioned(top: 12, right: 12, child: trailing!),
              if (onEditBanner != null)
                Positioned(
                  right: 12,
                  top: _bannerH - 12 - 42,
                  child: GestureDetector(
                    onTap: onEditBanner,
                    child: Container(
                      width: 42,
                      height: 42,
                      decoration: outfitGlass(radius: 21),
                      child: const Icon(
                        Icons.photo_camera_rounded,
                        size: 19,
                        color: AuthColors.ink,
                      ),
                    ),
                  ),
                ),
              Positioned(
                top: _bannerH - _avatar / 2,
                left: 0,
                right: 0,
                child: Center(
                  child: GestureDetector(
                    onTap: onEditAvatar,
                    child: Stack(
                      clipBehavior: Clip.none,
                      children: [
                        Container(
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            boxShadow: [
                              BoxShadow(
                                color: AuthColors.violetGlow.withValues(alpha: 0.35),
                                blurRadius: 26,
                                offset: const Offset(0, 10),
                              ),
                            ],
                          ),
                          child: AuthorAvatar(url: avatarUrl, size: _avatar, ring: true),
                        ),
                        if (uploadingAvatar)
                          Positioned.fill(
                            child: Container(
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: Colors.black.withValues(alpha: 0.35),
                              ),
                              child: const Center(
                                child: CircularProgressIndicator(
                                  color: Colors.white,
                                  strokeWidth: 2.5,
                                ),
                              ),
                            ),
                          ),
                        if (onEditAvatar != null)
                          Positioned(
                            right: 2,
                            bottom: 2,
                            child: Container(
                              width: 34,
                              height: 34,
                              decoration: BoxDecoration(
                                color: AuthColors.ink,
                                shape: BoxShape.circle,
                                border: Border.all(color: Colors.white, width: 3),
                              ),
                              child: const Icon(
                                Icons.photo_camera_rounded,
                                size: 15,
                                color: Colors.white,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        if (name != null && name!.isNotEmpty)
          Text(
            name!,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontFamily: 'serif',
              fontSize: 30,
              fontWeight: FontWeight.w600,
              color: AuthColors.ink,
            ),
          ),
        if (username != null && username!.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 2),
            child: Text(
              '@$username',
              style: const TextStyle(fontSize: 14, color: AuthColors.muted),
            ),
          ),
        if (isPrivate)
          Padding(
            padding: const EdgeInsets.only(top: 10),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: outfitGlass(radius: 16),
              child: const Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.lock_outline_rounded, size: 14, color: AuthColors.ink),
                  SizedBox(width: 6),
                  Text(
                    'Private account',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: AuthColors.ink,
                    ),
                  ),
                ],
              ),
            ),
          ),
        if (bio != null)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
            child: Text(
              bio,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 14, height: 1.45, color: AuthColors.ink),
            ),
          ),
        if (socials.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 14),
            child: Wrap(
              alignment: WrapAlignment.center,
              spacing: 8,
              runSpacing: 8,
              children: socials,
            ),
          ),
      ],
    );
  }
}