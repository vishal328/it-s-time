// Play review (Broken Functionality): picking a Google account came back to Welcome with nothing shown.
// Android reports a refused account ("[16] Account reauth failed", e.g. an unregistered signing key) as a
// cancellation; only the person closing the sheet may be silent, everything else shows an error.
import 'package:flutter_test/flutter_test.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:vibra_app/core/auth/social_sign_in.dart';

GoogleSignInException err(GoogleSignInExceptionCode code, [String? description]) =>
    GoogleSignInException(code: code, description: description);

void main() {
  test('closing the account sheet is a cancel (silent)', () {
    expect(isGoogleUserCancel(err(GoogleSignInExceptionCode.canceled, 'activity is cancelled by the user.')), isTrue);
    expect(isGoogleUserCancel(err(GoogleSignInExceptionCode.canceled)), isTrue);
    expect(isGoogleUserCancel(err(GoogleSignInExceptionCode.interrupted)), isTrue);
  });

  test('a picked account that Google refuses is an error (a toast), not a cancel', () {
    expect(isGoogleUserCancel(err(GoogleSignInExceptionCode.canceled, '[16] Account reauth failed.')), isFalse);
    expect(isGoogleUserCancel(err(GoogleSignInExceptionCode.canceled, 'Something else went wrong')), isFalse);
    expect(isGoogleUserCancel(err(GoogleSignInExceptionCode.clientConfigurationError, 'bad client')), isFalse);
    expect(isGoogleUserCancel(err(GoogleSignInExceptionCode.unknownError)), isFalse);
  });
}
