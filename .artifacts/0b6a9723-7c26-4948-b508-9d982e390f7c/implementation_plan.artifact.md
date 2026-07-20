# Fix Login Null Cast Error

The goal is to fix the `type 'Null' is not a subtype of type 'String'` error occurring during login. This usually happens when the API response has missing or different keys than expected by the models.

## User Review Required

> [!IMPORTANT]
> I am making the models more robust by providing default values for missing fields. However, if the API uses completely different keys (e.g., `token` instead of `accessToken`), the login might still fail to save the token. I will add logging to help identify the exact response structure if it continues to fail.

## Proposed Changes

### Core Models

#### [MODIFY] [driver.dart](file:///D:/puvana_driver/lib/models/driver.dart)
#### [MODIFY] [stop.dart](file:///D:/puvana_driver/lib/models/stop.dart)
#### [MODIFY] [daily_route.dart](file:///D:/puvana_driver/lib/models/daily_route.dart)
#### [MODIFY] [saved_location.dart](file:///D:/puvana_driver/lib/models/saved_location.dart)
- Update all `fromJson` factories to use null-safe parsing (e.g., `json['key'] as String? ?? ''`).
- Use safe double/int parsing.

### Services

#### [MODIFY] [auth_service.dart](file:///D:/puvana_driver/lib/services/auth_service.dart)
- Update login response parsing to be null-safe.
- Add support for both `accessToken` and `token` keys.
- Add debug logging to print the response body if parsing fails.

## Verification Plan

### Automated Tests
- I will run the `widget_test.dart` to ensure basic app building still works.
- I will create a unit test for the `Driver` model to verify it handles nulls correctly.

### Manual Verification
- The user should try logging in again and check if the error is gone or if a more descriptive error/log appears.
