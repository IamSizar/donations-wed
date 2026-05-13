const String baseUrl = 'https://iamsizar.com/perccentage/percentage/api/';

bool _isPrivateIpv4Host(String host) {
  final match = RegExp(
    r'^(\d{1,3})\.(\d{1,3})\.(\d{1,3})\.(\d{1,3})$',
  ).firstMatch(host);
  if (match == null) return false;

  final parts = List<int>.generate(
    4,
    (index) => int.tryParse(match.group(index + 1) ?? '') ?? -1,
  );
  if (parts.any((part) => part < 0 || part > 255)) return false;

  if (parts[0] == 10) return true;
  if (parts[0] == 127) return true;
  if (parts[0] == 169 && parts[1] == 254) return true;
  if (parts[0] == 172 && parts[1] >= 16 && parts[1] <= 31) return true;
  if (parts[0] == 192 && parts[1] == 168) return true;
  return false;
}

bool get demoOtpUiEnabled {
  final host = Uri.tryParse(baseUrl)?.host.toLowerCase() ?? '';
  if (host.isEmpty) return false;
  if (host == 'localhost' || host == '127.0.0.1' || host == '::1') {
    return true;
  }
  if (host.endsWith('.local')) {
    return true;
  }
  if (_isPrivateIpv4Host(host)) {
    return true;
  }
  return host.startsWith('fc') ||
      host.startsWith('fd') ||
      host.startsWith('fe80:');
}

/// Project root for uploaded/static files (sibling of `api/`, not inside it).
/// Must end with `/` so [Uri.resolve] appends paths like `images/...` correctly.
String get publicBaseUrl {
  String root;
  if (baseUrl.endsWith('/api/')) {
    root = baseUrl.substring(0, baseUrl.length - 5);
  } else if (baseUrl.endsWith('api/')) {
    root = baseUrl.substring(0, baseUrl.length - 4);
  } else {
    root = baseUrl;
  }
  if (root.endsWith('/')) return root;
  return '$root/';
}

const String loginUrl = '$baseUrl/auth/login/';

/// Request a real OTP over OTPIQ using the PHP backend session.
const String otpRequestUrl = '${baseUrl}auth/otp/request/';

/// Verify a real OTP and receive the authenticated API session.
const String otpVerifyUrl = '${baseUrl}auth/otp/verify/';

/// GET with `?action=...` — used by flows that still need a CSRF token, like campaigns.
const String loginGetTokenUrl = '${baseUrl}auth/login/get_token.php';

/// POST JSON: `user_id`, `role_id`. Returning users keep an existing role (`role_unchanged`).
const String chooseRoleUrl = '${baseUrl}choose_role/';

/// Campaigns list: GET with `page`, `per_page`, and `csrf_token` (action `campaigns`).
/// Must match your PHP (e.g. `campaigns/index.php`). Returns fresh `csrf_token` in JSON.
const String featuredCampaignsUrl = '${baseUrl}campaigns/';
const String profileApiUrlSet = '${baseUrl}profile/set/';

/// GET `?user_id=` — returns `status`, `account` (`getUserAccountForClient`).
const String profileApiUrlGet = '${baseUrl}profile/get/';

/// If your script is `api/get/index.php` (not under `profile/`), [fetchUserAccount] tries this too.
const String accountGetUrlAlternate = '${baseUrl}get/';

/// POST: `campaigns_id`, `message`, `amount`, `payment_method` (form body).
/// Optional GET query: `user_id`. Adjust path to match your PHP file under `api/`.
const String insertDonationUsersUrl = '${baseUrl}donate/';

/// POST (preferred) or GET: `user_id`. Returns `success`, `summary`, `items`.
/// Adjust path to match your PHP file under `api/`.
const String myDonationsHistoryUrl = '${baseUrl}donate/my_donations.php';

/// POST JSON: beneficiary project request (`insertBeneficiaryProjectRequest`).
/// Include `user_id` (int) when the client is logged in — from prefs key `id_user`.
/// Adjust filename/path to match your PHP under `api/`.
const String submitBeneficiaryProjectUrl =
    '${baseUrl}beneficiary_project_requests/';

const String communityDirectoryUrl = '${baseUrl}community/';
const String marketplaceProductsUrl = '${baseUrl}marketplace/';
const String volunteerMissionsUrl = '${baseUrl}volunteer_hub/';
const String partnersUrl = '${baseUrl}partners/';
const String mediaPostsUrl = '${baseUrl}media/';
const String appNotificationsUrl = '${baseUrl}notifications/';
const String deviceTokensUrl = '${baseUrl}device_tokens/';
const String dashboardSummaryUrl = '${baseUrl}dashboard/';
const String roleHistoryUrl = '${baseUrl}history/';
const String beneficiaryCasesUrl = '${baseUrl}beneficiary_cases/';
const String sponsorshipsUrl = '${baseUrl}sponsorships/';
const String inKindDonationsUrl = '${baseUrl}in_kind_donations/';
const String marriageProfilesUrl = '${baseUrl}marriage/';
const String supportTicketsUrl = '${baseUrl}support/';
const String reportsUrl = '${baseUrl}reports/';
