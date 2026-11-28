
from pathlib import Path

file_path = Path("lib/api_service.dart")
source = file_path.read_text(encoding="utf-8")

marker = "// ============================================================\n// AFFILIATE EARNINGS"

method = '''
// ------------------------------------------------------------
// CREATE MARKETPLACE PRODUCT AFFILIATE LINK
// ------------------------------------------------------------

static Future<Map<String, dynamic>> createMarketplaceAffiliateLink({
  required int productId,
}) async {
  final headers = await _authHeaders();

  final response = await http.post(
    Uri.parse(
      '$baseUrl/api/v1/affiliate-links/marketplace',
    ),
    headers: headers,
    body: jsonEncode({
      'product_id': productId,
    }),
  );

  final data = jsonDecode(response.body);

  if (response.statusCode == 200) {
    if (data is Map<String, dynamic>) {
      return data;
    }

    throw Exception(
      'Invalid Marketplace Affiliate Link response.',
    );
  }

  throw Exception(
    data is Map<String, dynamic>
        ? data['detail']?.toString() ??
            data['error']?.toString() ??
            data['message']?.toString() ??
            'Unable to create Marketplace Affiliate Link '
                '(${response.statusCode})'
        : 'Unable to create Marketplace Affiliate Link '
            '(${response.statusCode})',
  );
}

'''

if "createMarketplaceAffiliateLink" in source:
    raise SystemExit("STOP: Marketplace API method already exists.")

if source.count(marker) != 1:
    raise SystemExit("STOP: Expected insertion marker was not found exactly once.")

file_path.write_text(
    source.replace(marker, method + marker, 1),
    encoding="utf-8",
)

print("SUCCESS: Marketplace API method inserted.")
