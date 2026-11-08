import 'package:flutter_test/flutter_test.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:ustoz_jurnalist/features/accounts/service.dart';

void main() {
  test('user cancellation is not reported as an unselected account', () {
    final message = googleSignInFailureMessage(
      const GoogleSignInException(code: GoogleSignInExceptionCode.canceled),
      isIOS: false,
    );

    expect(message, contains('yakunlanmadi'));
    expect(message, contains('release SHA-1'));
    expect(message, isNot(contains('akkaunt tanlanmadi')));
  });

  test('Google configuration errors identify Android OAuth settings', () {
    final message = googleSignInFailureMessage(
      const GoogleSignInException(
        code: GoogleSignInExceptionCode.clientConfigurationError,
      ),
      isIOS: false,
    );

    expect(message, contains('Package ID'));
    expect(message, contains('release SHA-1'));
    expect(message, contains('Web client ID'));
  });

  test('interrupted authentication is distinct from cancellation', () {
    final cancelled = googleSignInFailureMessage(
      const GoogleSignInException(code: GoogleSignInExceptionCode.canceled),
      isIOS: false,
    );
    final interrupted = googleSignInFailureMessage(
      const GoogleSignInException(code: GoogleSignInExceptionCode.interrupted),
      isIOS: false,
    );

    expect(interrupted, contains('uzilib'));
    expect(interrupted, isNot(cancelled));
  });
}
