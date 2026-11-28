
from pathlib import Path

file_path = Path("lib/marketplace_product_details_screen.dart")
source = file_path.read_text(encoding="utf-8")

start_marker = "  Future<void> _generateAffiliateLink() async {"
end_marker = "\n  @override\n  Widget build(BuildContext context) {"

if source.count(start_marker) != 1:
    raise SystemExit("STOP: Could not identify the method exactly once.")

start = source.index(start_marker)
end = source.index(end_marker, start)

replacement = """  Future<void> _generateAffiliateLink() async {
    final productId = _intValue('id');

    if (productId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Product ID is missing. Unable to generate affiliate link.',
          ),
        ),
      );
      return;
    }

    setState(() {
      _isGeneratingAffiliateLink = true;
    });

    try {
      final response =
          await ApiService.createMarketplaceAffiliateLink(
        productId: productId,
      );

      final link = response['link'];

      if (link is Map<String, dynamic>) {
        final affiliateUrl =
            link['affiliate_url']?.toString();

        if (affiliateUrl != null &&
            affiliateUrl.isNotEmpty) {
          setState(() {
            _affiliateUrl = affiliateUrl;
          });

          if (!mounted) return;

          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text(
                'Affiliate link generated successfully.',
              ),
            ),
          );

          return;
        }
      }

      throw Exception(
        'Affiliate link was not returned by the server.',
      );
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            e.toString().replaceFirst(
              'Exception: ',
              '',
            ),
          ),
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          _isGeneratingAffiliateLink = false;
        });
      }
    }
  }
"""

file_path.write_text(
    source[:start] + replacement + source[end:],
    encoding="utf-8",
)

print("SUCCESS: Marketplace product link method replaced.")
