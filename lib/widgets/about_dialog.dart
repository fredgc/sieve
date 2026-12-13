import 'package:flutter/material.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:url_launcher/url_launcher.dart';

import '../l10n/l10n_extension.dart';
import 'html_doc_viewer.dart';

/// Shows the About & Help dialog for the Sieve of Eratosthenes app.
void showSieveAboutDialog(BuildContext context) async {
  String version = '3.0.5+1';
  try {
    final info = await PackageInfo.fromPlatform();
    version = '${info.version}+${info.buildNumber}';
  } catch (_) {}

  if (!context.mounted) return;

  showDialog(
    context: context,
    builder: (context) => SieveAboutDialog(version: version),
  );
}

/// Helper to open external links safely or route internal docs to modals.
Future<void> _handleLinkTap(BuildContext context, String? href) async {
  if (href == null || href.isEmpty) return;
  if (href.contains('analogy')) {
    showAnalogyDialog(context);
    return;
  }
  if (href.contains('privacy')) {
    showPrivacyPolicyDialog(context);
    return;
  }
  if (href.contains('terms')) {
    showTermsOfServiceDialog(context);
    return;
  }
  final uri = Uri.tryParse(href);
  if (uri != null && await canLaunchUrl(uri)) {
    await launchUrl(uri, mode: LaunchMode.externalApplication);
  }
}

/// Helper to open external links safely.
Future<void> _launchExternalUrl(String? url) async {
  if (url == null || url.isEmpty) return;
  final uri = Uri.tryParse(url);
  if (uri != null && await canLaunchUrl(uri)) {
    await launchUrl(uri, mode: LaunchMode.externalApplication);
  }
}

ButtonStyle _docActionButtonStyle({
  required bool isDark,
  required Color backgroundColor,
  required Color foregroundColor,
  required Color borderColor,
}) {
  final focusColor = isDark ? Colors.white : const Color(0xFF1E152A);
  return ElevatedButton.styleFrom(
    backgroundColor: backgroundColor,
    foregroundColor: foregroundColor,
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
  ).copyWith(
    side: WidgetStateProperty.resolveWith<BorderSide?>((states) {
      if (states.contains(WidgetState.focused)) {
        return BorderSide(color: focusColor, width: 3.0);
      }
      return BorderSide(color: borderColor);
    }),
  );
}

class SieveAboutDialog extends StatelessWidget {
  final String version;

  const SieveAboutDialog({super.key, required this.version});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final screenSize = MediaQuery.of(context).size;
    final dialogWidth = (screenSize.width * 0.85).clamp(320.0, 620.0);
    final dialogHeight = (screenSize.height * 0.70).clamp(280.0, 520.0);

    return AlertDialog(
      backgroundColor: isDark ? const Color(0xFF1E152A) : Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(
          color: isDark ? const Color(0xFF531183) : const Color(0xFFC7B7E5),
          width: 1.5,
        ),
      ),
      titlePadding: const EdgeInsets.fromLTRB(20, 18, 20, 12),
      contentPadding: const EdgeInsets.symmetric(horizontal: 20),
      actionsPadding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
      title: Row(
        children: [
          Image.asset('assets/icons/icon.png', width: 36, height: 36),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  context.l10n.appTitle,
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                    color: isDark
                        ? const Color(0xFFE0D0FF)
                        : const Color(0xFF2E1065),
                  ),
                ),
                Text(
                  context.l10n.aboutDialogVersion(version),
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: isDark
                        ? const Color(0xFFA08FC2)
                        : const Color(0xFF5A4974),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
      content: SizedBox(
        width: dialogWidth,
        height: dialogHeight,
        child: HtmlDocAssetViewer(
          assetKey: 'about',
          errorText: 'Unable to load about documentation.',
          onTapUrl: (url) => _handleLinkTap(context, url),
        ),
      ),
      actions: [
        ElevatedButton.icon(
          onPressed: () => showAnalogyDialog(context),
          icon: const Icon(Icons.graphic_eq_rounded, size: 16),
          label: Text(context.l10n.aboutDialogHarmonicAnalogy),
          style: _docActionButtonStyle(
            isDark: isDark,
            backgroundColor: isDark
                ? const Color(0xFF240046)
                : const Color(0xFFF3EDFC),
            foregroundColor: isDark
                ? const Color(0xFF4CC9F0)
                : const Color(0xFF0284C7),
            borderColor: isDark
                ? const Color(0xFF4CC9F0)
                : const Color(0xFF0284C7),
          ),
        ),
        ElevatedButton.icon(
          onPressed: () => showPrivacyPolicyDialog(context),
          icon: const Icon(Icons.privacy_tip_outlined, size: 16),
          label: Text(context.l10n.aboutDialogPrivacyPolicy),
          style: _docActionButtonStyle(
            isDark: isDark,
            backgroundColor: isDark
                ? const Color(0xFF240046)
                : const Color(0xFFFEF3C7),
            foregroundColor: isDark
                ? const Color(0xFFFFD166)
                : const Color(0xFFB45309),
            borderColor: isDark
                ? const Color(0xFFFFD166)
                : const Color(0xFFD97706),
          ),
        ),
        ElevatedButton.icon(
          onPressed: () => showTermsOfServiceDialog(context),
          icon: const Icon(Icons.gavel_outlined, size: 16),
          label: Text(context.l10n.aboutDialogTermsOfService),
          style: _docActionButtonStyle(
            isDark: isDark,
            backgroundColor: isDark
                ? const Color(0xFF240046)
                : const Color(0xFFF3EDFC),
            foregroundColor: isDark
                ? const Color(0xFF4CC9F0)
                : const Color(0xFF0284C7),
            borderColor: isDark
                ? const Color(0xFF4CC9F0)
                : const Color(0xFF0284C7),
          ),
        ),
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(
            context.l10n.aboutDialogClose,
            style: TextStyle(
              color: isDark ? const Color(0xFFD4C2FC) : const Color(0xFF6B21A8),
            ),
          ),
        ),
      ],
    );
  }
}

void _showSimpleDocDialog({
  required BuildContext context,
  required String assetKey,
  required String errorText,
  required IconData icon,
  required Color iconColor,
  required String title,
}) {
  showDialog(
    context: context,
    builder: (context) {
      final isDark = Theme.of(context).brightness == Brightness.dark;
      final screenSize = MediaQuery.of(context).size;
      final dialogWidth = (screenSize.width * 0.85).clamp(320.0, 620.0);
      final dialogHeight = (screenSize.height * 0.70).clamp(280.0, 520.0);

      return AlertDialog(
        backgroundColor: isDark ? const Color(0xFF1E152A) : Colors.white,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(
            color: isDark ? const Color(0xFF531183) : const Color(0xFFC7B7E5),
            width: 1.5,
          ),
        ),
        titlePadding: const EdgeInsets.fromLTRB(20, 18, 20, 12),
        contentPadding: const EdgeInsets.symmetric(horizontal: 20),
        actionsPadding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
        title: Row(
          children: [
            Icon(icon, color: iconColor, size: 24),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                title,
                style: TextStyle(
                  color: isDark
                      ? const Color(0xFFE0D0FF)
                      : const Color(0xFF2E1065),
                  fontWeight: FontWeight.bold,
                  fontSize: 18,
                ),
              ),
            ),
          ],
        ),
        content: SizedBox(
          width: dialogWidth,
          height: dialogHeight,
          child: HtmlDocAssetViewer(
            assetKey: assetKey,
            errorText: errorText,
            onTapUrl: _launchExternalUrl,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: Text(
              context.l10n.aboutDialogClose,
              style: TextStyle(
                color: isDark
                    ? const Color(0xFFD4C2FC)
                    : const Color(0xFF6B21A8),
              ),
            ),
          ),
        ],
      );
    },
  );
}

/// Modal dialog displaying the Audio-Visual Analogy documentation.
void showAnalogyDialog(BuildContext context) {
  _showSimpleDocDialog(
    context: context,
    assetKey: 'analogy',
    errorText: 'Unable to load analogy documentation.',
    icon: Icons.graphic_eq_rounded,
    iconColor: const Color(0xFF00B4D8),
    title: context.l10n.analogyDialogTitle,
  );
}

/// Modal dialog displaying the App's Zero-PII, COPPA-compliant Privacy Policy.
void showPrivacyPolicyDialog(BuildContext context) {
  _showSimpleDocDialog(
    context: context,
    assetKey: 'privacy',
    errorText: 'Unable to load privacy policy.',
    icon: Icons.privacy_tip_rounded,
    iconColor: const Color(0xFFFFD166),
    title: context.l10n.privacyPolicyDialogTitle,
  );
}

/// Modal dialog displaying the Terms of Service.
void showTermsOfServiceDialog(BuildContext context) {
  _showSimpleDocDialog(
    context: context,
    assetKey: 'terms',
    errorText: 'Unable to load terms of service.',
    icon: Icons.gavel_rounded,
    iconColor: const Color(0xFF00B4D8),
    title: context.l10n.termsOfServiceDialogTitle,
  );
}
