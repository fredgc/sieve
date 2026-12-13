import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_widget_from_html_core/'
    'flutter_widget_from_html_core.dart';

import '../l10n/l10n_extension.dart';
import '../models/tv_mode.dart';

/// Loads a localized HTML asset once per locale and renders it via
/// [HtmlDocViewer] without resetting the Future on parent rebuilds.
class HtmlDocAssetViewer extends StatefulWidget {
  final String assetKey;
  final String errorText;
  final Future<void> Function(String url)? onTapUrl;

  const HtmlDocAssetViewer({
    super.key,
    required this.assetKey,
    required this.errorText,
    this.onTapUrl,
  });

  @override
  State<HtmlDocAssetViewer> createState() => _HtmlDocAssetViewerState();
}

class _HtmlDocAssetViewerState extends State<HtmlDocAssetViewer> {
  Future<String>? _future;
  Locale? _loadedLocale;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final locale = Localizations.maybeLocaleOf(context);
    if (_future == null || _loadedLocale != locale) {
      _loadedLocale = locale;
      _future = loadLocalizedHtmlAsset(context, widget.assetKey);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return FutureBuilder<String>(
      future: _future,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(
            child: CircularProgressIndicator(color: Color(0xFF9D4EDD)),
          );
        }
        if (snapshot.hasError || !snapshot.hasData) {
          return Center(
            child: Text(
              widget.errorText,
              style: TextStyle(
                color: isDark ? Colors.white70 : const Color(0xFF5A4974),
              ),
            ),
          );
        }
        return HtmlDocViewer(
          html: snapshot.data!,
          onTapUrl: widget.onTapUrl,
        );
      },
    );
  }
}

/// Renders localized HTML documentation with D-pad scrolling and plain-URL
/// link formatting on Android TV, and clickable links + text selection on
/// touch/desktop platforms.
class HtmlDocViewer extends StatefulWidget {
  final String html;
  final Future<void> Function(String url)? onTapUrl;

  const HtmlDocViewer({super.key, required this.html, this.onTapUrl});

  /// Replaces HTML anchor tags with non-clickable plain text + URL for TV.
  static String formatHtmlForTv(String html) {
    final anchorRegex = RegExp(
      r'''<a\b[^>]*\bhref\s*=\s*["']([^"']+)["'][^>]*>(.*?)</a>''',
      caseSensitive: false,
      dotAll: true,
    );
    return html.replaceAllMapped(anchorRegex, (match) {
      final href = (match.group(1) ?? '').trim();
      final inner = (match.group(2) ?? '').trim();
      final plainInner = inner.replaceAll(RegExp(r'<[^>]*>'), '').trim();

      if (href.startsWith('http://') || href.startsWith('https://')) {
        if (plainInner.isEmpty ||
            plainInner == href ||
            href.endsWith(plainInner)) {
          return '<span>$href</span>';
        }
        return '<span>$inner ($href)</span>';
      }
      return '<span>$inner</span>';
    });
  }

  @override
  State<HtmlDocViewer> createState() => _HtmlDocViewerState();
}

class _HtmlDocViewerState extends State<HtmlDocViewer> {
  final ScrollController _scrollController = ScrollController();
  late final FocusNode _scrollFocusNode = FocusNode(
    debugLabel: 'help_doc_scroll',
    onKeyEvent: _handleScrollKeyEvent,
  );
  bool _isFocused = false;

  static const double _tvScrollStep = 140.0;

  KeyEventResult _handleScrollKeyEvent(FocusNode node, KeyEvent event) {
    if (!TvMode.isTv || event is! KeyDownEvent) {
      return KeyEventResult.ignored;
    }
    final key = event.logicalKey;
    if (key == LogicalKeyboardKey.arrowDown) {
      if (_scrollController.hasClients &&
          _scrollController.offset <
              _scrollController.position.maxScrollExtent - 2.0) {
        final target = (_scrollController.offset + _tvScrollStep).clamp(
          0.0,
          _scrollController.position.maxScrollExtent,
        );
        _scrollController.animateTo(
          target,
          duration: const Duration(milliseconds: 120),
          curve: Curves.easeOut,
        );
        return KeyEventResult.handled;
      }
      node.focusInDirection(TraversalDirection.down);
      return KeyEventResult.handled;
    } else if (key == LogicalKeyboardKey.arrowUp) {
      if (_scrollController.hasClients && _scrollController.offset > 2.0) {
        final target = (_scrollController.offset - _tvScrollStep).clamp(
          0.0,
          _scrollController.position.maxScrollExtent,
        );
        _scrollController.animateTo(
          target,
          duration: const Duration(milliseconds: 120),
          curve: Curves.easeOut,
        );
        return KeyEventResult.handled;
      }
      return KeyEventResult.handled;
    } else if (key == LogicalKeyboardKey.arrowLeft ||
        key == LogicalKeyboardKey.arrowRight) {
      // Allow jumping directly from the text pane to the dialog action buttons.
      node.focusInDirection(TraversalDirection.down);
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  @override
  void dispose() {
    _scrollFocusNode.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final isTv = TvMode.isTv;
    final renderedHtml = isTv
        ? HtmlDocViewer.formatHtmlForTv(widget.html)
        : widget.html;

    final htmlWidget = HtmlWidget(
      renderedHtml,
      textStyle: TextStyle(
        color: isDark ? Colors.white70 : const Color(0xFF2A1E3D),
        fontSize: 13,
        height: 1.45,
      ),
      onTapUrl: isTv || widget.onTapUrl == null
          ? null
          : (url) async {
              await widget.onTapUrl!(url);
              return true;
            },
      customWidgetBuilder: (element) {
        if (element.id == 'title-block-header' ||
            (element.localName == 'h1' && element.classes.contains('title'))) {
          return const SizedBox.shrink();
        }
        return null;
      },
      customStylesBuilder: (element) {
        if (element.localName == 'a' && !isTv) {
          return {
            'color': isDark ? '#00B4D8' : '#0284C7',
            'text-decoration': 'underline',
          };
        }
        if (element.localName == 'h1') {
          return {
            'color': isDark ? '#E0D0FF' : '#2E1065',
            'font-size': '16px',
            'font-weight': 'bold',
          };
        }
        if (element.localName == 'h2') {
          return {
            'color': isDark ? '#D4C2FC' : '#5B21B6',
            'font-size': '14.5px',
            'font-weight': 'bold',
          };
        }
        return null;
      },
    );

    final scrollView = Scrollbar(
      controller: _scrollController,
      thumbVisibility: isTv,
      child: SingleChildScrollView(
        controller: _scrollController,
        padding: isTv ? const EdgeInsets.only(right: 12) : EdgeInsets.zero,
        child: htmlWidget,
      ),
    );

    if (isTv) {
      return Focus(
        focusNode: _scrollFocusNode,
        autofocus: true,
        onFocusChange: (focused) {
          if (mounted) {
            setState(() => _isFocused = focused);
          }
        },
        child: Container(
          padding: const EdgeInsets.all(6),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color: _isFocused
                  ? (isDark ? const Color(0xFFFFD166) : const Color(0xFF7B2CBF))
                  : Colors.transparent,
              width: 2.0,
            ),
          ),
          child: scrollView,
        ),
      );
    }

    return SelectionArea(child: scrollView);
  }
}
