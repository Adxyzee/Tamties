import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

/// Service untuk mengambil metadata produk dari URL (Open Graph, meta tags, dll).
/// Mendukung Shopee, Tokopedia, Lazada, TikTok Shop, dll.
class LinkPreviewService {
  /// Fetch metadata dari URL produk.
  /// Mengembalikan map berisi: title, image, description, price
  static Future<Map<String, String>> fetchProductMetadata(String url) async {
    try {
      final uri = Uri.parse(url);
      final response = await http.get(
        uri,
        headers: {
          'User-Agent':
              'Mozilla/5.0 (Linux; Android 13; Pixel 7) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/120.0.0.0 Mobile Safari/537.36',
          'Accept': 'text/html,application/xhtml+xml,application/xml;q=0.9,*/*;q=0.8',
          'Accept-Language': 'id-ID,id;q=0.9,en-US;q=0.8,en;q=0.7',
        },
      ).timeout(const Duration(seconds: 10));

      if (response.statusCode != 200) {
        debugPrint('LinkPreview: HTTP ${response.statusCode}');
        return {};
      }

      final html = response.body;
      final result = <String, String>{};

      // ── Open Graph tags ────────────────────────────────────────────────
      result['title'] = _extractMeta(html, 'og:title') ?? 
                        _extractMeta(html, 'twitter:title') ?? 
                        _extractTitle(html) ?? '';
      
      result['image'] = _extractMeta(html, 'og:image') ?? 
                        _extractMeta(html, 'twitter:image') ?? 
                        _extractMeta(html, 'og:image:url') ?? 
                        _extractMeta(html, 'og:image:secure_url') ?? '';
      
      result['description'] = _extractMeta(html, 'og:description') ?? 
                              _extractMeta(html, 'twitter:description') ?? 
                              _extractMeta(html, 'description') ?? '';

      // ── Price extraction ────────────────────────────────────────────────
      result['price'] = _extractPrice(html) ?? '';

      // ── Fallback image extraction jika og:image tidak ditemukan ───────────
      if (result['image']!.isEmpty) {
        // Coba dari JSON-LD
        final jsonLdImage = _extractJsonLdImage(html);
        if (jsonLdImage != null) {
          result['image'] = jsonLdImage;
        } else {
          // Coba dari data attributes
          final dataImage = _extractDataImage(html);
          if (dataImage != null) {
            result['image'] = dataImage;
          }
        }
      }

      // ── Clean up ───────────────────────────────────────────────────────
      // Shopee sometimes puts " | Shopee Indonesia" in title
      result['title'] = _cleanTitle(result['title']!);
      
      // Ensure image URL is absolute
      if (result['image']!.isNotEmpty && !result['image']!.startsWith('http')) {
        if (result['image']!.startsWith('//')) {
          result['image'] = 'https:${result['image']}';
        } else {
          result['image'] = '${uri.scheme}://${uri.host}${result['image']}';
        }
      }

      debugPrint('LinkPreview: title=${result['title']}, image=${result['image']?.substring(0, result['image']!.length > 80 ? 80 : result['image']!.length)}, price=${result['price']}');

      return result;
    } catch (e) {
      debugPrint('LinkPreview error: $e');
      return {};
    }
  }

  /// Extract meta content by property/name
  static String? _extractMeta(String html, String property) {
    // Try property= first (og:xxx)
    var regex = RegExp(
      '<meta[^>]*(?:property|name)="$property"[^>]*content="([^"]*)"',
      caseSensitive: false,
    );
    var match = regex.firstMatch(html);
    if (match != null) return _decodeHtmlEntities(match.group(1) ?? '');

    // Try content= before property (reversed order)
    regex = RegExp(
      '<meta[^>]*content="([^"]*)"[^>]*(?:property|name)="$property"',
      caseSensitive: false,
    );
    match = regex.firstMatch(html);
    if (match != null) return _decodeHtmlEntities(match.group(1) ?? '');

    return null;
  }

  /// Extract <title> tag
  static String? _extractTitle(String html) {
    final regex = RegExp(r'<title[^>]*>(.*?)</title>', caseSensitive: false, dotAll: true);
    final match = regex.firstMatch(html);
    if (match != null) {
      return _decodeHtmlEntities(match.group(1)?.trim() ?? '');
    }
    return null;
  }

  /// Extract price from various e-commerce patterns
  static String? _extractPrice(String html) {
    // Pattern 1: JSON-LD price
    final jsonLdRegex = RegExp(r'"price"\s*:\s*"?(\d+[\.,]?\d*)"?', caseSensitive: false);
    var match = jsonLdRegex.firstMatch(html);
    if (match != null) return match.group(1)?.replaceAll('.', '').replaceAll(',', '');

    // Pattern 2: meta price
    final metaPrice = _extractMeta(html, 'product:price:amount');
    if (metaPrice != null && metaPrice.isNotEmpty) return metaPrice;

    // Pattern 3: Rp pattern in content
    final rpRegex = RegExp(r'Rp\s*([\d\.]+(?:,\d+)?)', caseSensitive: false);
    match = rpRegex.firstMatch(html);
    if (match != null) return match.group(1)?.replaceAll('.', '').replaceAll(',', '');

    // Pattern 4: price in data attributes
    final dataPriceRegex = RegExp(r'data-price="(\d+[\.,]?\d*)"', caseSensitive: false);
    match = dataPriceRegex.firstMatch(html);
    if (match != null) return match.group(1);

    return null;
  }

  /// Clean title from marketplace suffixes
  static String _cleanTitle(String title) {
    // Remove common marketplace suffixes
    final suffixes = [
      ' | Shopee Indonesia',
      ' - Shopee Indonesia', 
      ' | Tokopedia',
      ' - Tokopedia',
      ' | Lazada Indonesia',
      ' - Lazada.co.id',
      ' | TikTok Shop',
      ' - TikTok Shop',
    ];
    for (final suffix in suffixes) {
      if (title.endsWith(suffix)) {
        title = title.substring(0, title.length - suffix.length);
      }
    }
    return title.trim();
  }

  /// Decode common HTML entities
  static String _decodeHtmlEntities(String text) {
    return text
        .replaceAll('&amp;', '&')
        .replaceAll('&lt;', '<')
        .replaceAll('&gt;', '>')
        .replaceAll('&quot;', '"')
        .replaceAll('&#39;', "'")
        .replaceAll('&#x27;', "'")
        .replaceAll('&apos;', "'")
        .replaceAll('&#x2F;', '/')
        .replaceAll('&nbsp;', ' ');
  }

  /// Extract image from JSON-LD structured data
  static String? _extractJsonLdImage(String html) {
    final jsonLdRegex = RegExp(r'"image"\s*:\s*"([^"]*)"', caseSensitive: false);
    final match = jsonLdRegex.firstMatch(html);
    if (match != null) {
      return _decodeHtmlEntities(match.group(1) ?? '');
    }
    return null;
  }

  /// Extract image from data attributes (common in e-commerce)
  static String? _extractDataImage(String html) {
    final patterns = [
      r'data-image="([^"]*)"',
      r'data-src="([^"]*)"',
      r'data-original="([^"]*)"',
      r'data-thumbnail="([^"]*)"',
      r'src="([^"]*\.(?:jpg|jpeg|png|gif|webp))"[^>]*alt="[^"]*product',
    ];
    
    for (final pattern in patterns) {
      final regex = RegExp(pattern, caseSensitive: false);
      final match = regex.firstMatch(html);
      if (match != null) {
        final url = _decodeHtmlEntities(match.group(1) ?? '');
        if (url.isNotEmpty && !url.contains('placeholder') && !url.contains('default')) {
          return url;
        }
      }
    }
    return null;
  }
}
